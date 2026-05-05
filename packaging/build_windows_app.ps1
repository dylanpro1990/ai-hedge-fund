param(
    [switch]$Clean
)

$ErrorActionPreference = "Stop"

$RepoRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$FrontendDir = Join-Path $RepoRoot "app\frontend"
$BuildDir = Join-Path "C:\tmp" "ai-hedge-fund-pyinstaller"
$DistDir = Join-Path $RepoRoot "dist\AI Hedge Fund"

function Require-Command($Name, $InstallHint) {
    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        throw "$Name is required. $InstallHint"
    }
}

function Invoke-Python {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$Args)

    if (Get-Command poetry -ErrorAction SilentlyContinue) {
        & poetry run python @Args
    } else {
        & python @Args
    }
}

Set-Location $RepoRoot
$env:NODE_OPTIONS = "--max-old-space-size=4096"

Require-Command "node" "Install Node.js from https://nodejs.org/."
Require-Command "npm" "Install Node.js from https://nodejs.org/."
Require-Command "python" "Install Python 3.11+ from https://python.org/."

if ($Clean) {
    Remove-Item -LiteralPath $BuildDir -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $DistDir -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host "[1/4] Building frontend..."
Set-Location $FrontendDir
if (-not (Test-Path "node_modules")) {
    & npm install
    if ($LASTEXITCODE -ne 0) {
        throw "npm install failed with exit code $LASTEXITCODE"
    }
}
# The repository's npm build script runs TypeScript's full type checker first.
# Packaging only needs production assets, so call Vite directly.
& npm exec -- vite build
if ($LASTEXITCODE -ne 0) {
    throw "Vite build failed with exit code $LASTEXITCODE"
}

Set-Location $RepoRoot

Write-Host "[2/4] Checking PyInstaller..."
Invoke-Python -c "import importlib.util, sys; sys.exit(0 if importlib.util.find_spec('uvicorn') and importlib.util.find_spec('fastapi') and importlib.util.find_spec('dotenv') else 1)"
if ($LASTEXITCODE -ne 0) {
    Write-Host "Backend dependencies are not installed in the active Python environment. Installing project dependencies..."
    Invoke-Python -m pip install --user .
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to install Python project dependencies."
    }
}

Invoke-Python -c "import importlib.util, sys; sys.exit(0 if importlib.util.find_spec('webview') else 1)"
if ($LASTEXITCODE -ne 0) {
    Write-Host "pywebview is not installed in the active Python environment. Installing it..."
    Invoke-Python -m pip install --user pywebview
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to install pywebview."
    }
}

Invoke-Python -c "import importlib.util, sys; sys.exit(0 if importlib.util.find_spec('PyInstaller') else 1)"
if ($LASTEXITCODE -ne 0) {
    Write-Host "PyInstaller is not installed in the active Python environment. Installing it..."
    Invoke-Python -m pip install --user pyinstaller
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to install PyInstaller."
    }
}

Write-Host "[3/4] Creating Windows executable..."
$Separator = ";"
Invoke-Python "packaging\run_pyinstaller.py" `
    --noconfirm `
    --clean `
    --name "AI Hedge Fund" `
    --onedir `
    --console `
    --distpath (Join-Path $RepoRoot "dist") `
    --workpath $BuildDir `
    --add-data "app\frontend\dist$($Separator)app\frontend\dist" `
    --add-data "src\llm\api_models.json$($Separator)src\llm" `
    --add-data "src\llm\ollama_models.json$($Separator)src\llm" `
    --add-data ".env.example$($Separator)." `
    --collect-submodules "webview" `
    --collect-submodules "app" `
    --collect-submodules "src" `
    --collect-submodules "v2" `
    "packaging\windows_launcher.py"
if ($LASTEXITCODE -ne 0) {
    throw "PyInstaller failed with exit code $LASTEXITCODE"
}

Write-Host "[4/4] Adding helper files..."
$ReadmePath = Join-Path $DistDir "README-Windows.txt"
@"
AI Hedge Fund for Windows

Run:
  AI Hedge Fund.exe

Desktop mode:
  The app opens in its own Windows desktop window. It does not open a browser tab.

API keys:
  Put a .env file next to AI Hedge Fund.exe, or configure keys in the app settings.
  The packager intentionally does not copy your local .env secrets.

Data:
  Local SQLite data is stored in the data folder next to the executable.

Ports:
  Frontend: http://localhost:5173
  Backend:  http://localhost:8000

To rebuild:
  powershell -ExecutionPolicy Bypass -File packaging\build_windows_app.ps1 -Clean
"@ | Set-Content -LiteralPath $ReadmePath -Encoding UTF8

Write-Host ""
Write-Host "Done. Windows app folder:"
Write-Host "  $DistDir"
Write-Host ""
Write-Host "Start it with:"
Write-Host "  `"$DistDir\AI Hedge Fund.exe`""
