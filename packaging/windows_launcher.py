from __future__ import annotations

import contextlib
import os
import sys
import threading
import time
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.error import URLError
from urllib.request import urlopen

import uvicorn
import webview
from dotenv import load_dotenv


BACKEND_HOST = "127.0.0.1"
BACKEND_PORT = 8000
FRONTEND_HOST = "127.0.0.1"
FRONTEND_PORT = 5173


def is_frozen() -> bool:
    return bool(getattr(sys, "frozen", False))


def app_root() -> Path:
    if is_frozen():
        return Path(getattr(sys, "_MEIPASS"))
    return Path(__file__).resolve().parents[1]


def runtime_root() -> Path:
    if is_frozen():
        return Path(sys.executable).resolve().parent
    return app_root()


def frontend_dist_dir() -> Path:
    return app_root() / "app" / "frontend" / "dist"


def load_environment() -> None:
    root = runtime_root()
    candidates = [
        root / ".env",
        Path.cwd() / ".env",
        app_root() / ".env",
    ]
    for env_file in candidates:
        if env_file.exists():
            load_dotenv(env_file, override=False)

    data_dir = Path(os.environ.get("AI_HEDGE_FUND_DATA_DIR", root / "data"))
    data_dir.mkdir(parents=True, exist_ok=True)
    os.environ.setdefault("AI_HEDGE_FUND_DATA_DIR", str(data_dir))


class SpaRequestHandler(SimpleHTTPRequestHandler):
    def end_headers(self) -> None:
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def do_GET(self) -> None:
        requested = Path(self.translate_path(self.path))
        if not requested.exists() and not self.path.startswith("/assets/"):
            self.path = "/index.html"
        super().do_GET()


def wait_for_url(url: str, timeout_seconds: int = 60) -> bool:
    deadline = time.time() + timeout_seconds
    while time.time() < deadline:
        try:
            with urlopen(url, timeout=2):
                return True
        except (OSError, URLError):
            time.sleep(0.5)
    return False


def start_frontend_server() -> ThreadingHTTPServer:
    dist_dir = frontend_dist_dir()
    if not dist_dir.exists():
        raise RuntimeError(
            f"Frontend build not found: {dist_dir}\n"
            "Run packaging\\build_windows_app.ps1 first."
        )

    handler = lambda *args, **kwargs: SpaRequestHandler(  # noqa: E731
        *args,
        directory=str(dist_dir),
        **kwargs,
    )
    server = ThreadingHTTPServer((FRONTEND_HOST, FRONTEND_PORT), handler)
    thread = threading.Thread(target=server.serve_forever, name="frontend", daemon=True)
    thread.start()
    return server


def start_backend_server() -> uvicorn.Server:
    config = uvicorn.Config(
        "app.backend.main:app",
        host=BACKEND_HOST,
        port=BACKEND_PORT,
        log_level="info",
        reload=False,
    )
    server = uvicorn.Server(config)
    thread = threading.Thread(target=server.run, name="backend", daemon=True)
    thread.start()
    return server


def stop_servers(backend_server: uvicorn.Server, frontend_server: ThreadingHTTPServer) -> None:
    backend_server.should_exit = True
    with contextlib.suppress(Exception):
        frontend_server.shutdown()
    with contextlib.suppress(Exception):
        frontend_server.server_close()


def main() -> int:
    load_environment()
    print("Starting AI Hedge Fund for Windows...")
    print(f"Data directory: {os.environ['AI_HEDGE_FUND_DATA_DIR']}")

    frontend_server = start_frontend_server()
    backend_server = start_backend_server()

    frontend_url = f"http://localhost:{FRONTEND_PORT}"
    backend_url = f"http://localhost:{BACKEND_PORT}/"

    if not wait_for_url(backend_url, timeout_seconds=90):
        print("Backend did not become ready in time. Check the log above for details.")
        return 1

    wait_for_url(frontend_url, timeout_seconds=15)
    print(f"Opening desktop window: {frontend_url}")

    print("AI Hedge Fund is running. Close the app window to stop it.")
    try:
        webview.create_window(
            "AI Hedge Fund",
            frontend_url,
            width=1440,
            height=960,
            min_size=(1100, 720),
            confirm_close=True,
        )
        webview.start()
    except KeyboardInterrupt:
        print("\nStopping AI Hedge Fund...")
    finally:
        stop_servers(backend_server, frontend_server)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
