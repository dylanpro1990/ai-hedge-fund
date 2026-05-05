# Windows Packaging

This folder contains the Windows desktop packaging helper for the AI Hedge Fund web app.

## Build

From the repository root:

```powershell
powershell -ExecutionPolicy Bypass -File packaging\build_windows_app.ps1 -Clean
```

The output is written to:

```text
dist\AI Hedge Fund\AI Hedge Fund.exe
```

## Runtime Behavior

The executable starts the FastAPI backend on `http://localhost:8000`, serves the built React frontend on `http://localhost:5173`, and opens the UI in its own Windows desktop window.

Your local `.env` file is not bundled into the app. Put a `.env` file next to the executable if you want the packaged app to load API keys from disk.
