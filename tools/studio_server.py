#!/usr/bin/env python3
"""
3D Ludo Studio — Local Termux Server & Save API (Fase 6)
Menyajikan file statis repo ~/3d-ludo sekaligus endpoint API untuk menyimpan
langsung hasil edit .glb (aksesoris/material) dan JSON (papan/preset) ke repo.

Jalankan dari root repo 3d-ludo:
    python3 tools/studio_server.py --port 8080
"""

from __future__ import annotations

import argparse
import email.parser
import json
import os
import subprocess
import sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parent.parent
ALLOWED_PREFIXES = (
    "assets/pawns/",
    "modes/ludo/boards/",
    "web-studio/data/presets/",
)


def safe_repo_path(rel_path: str) -> Path:
    clean = rel_path.strip().lstrip("/").replace("\\", "/")
    if ".." in clean or not any(clean.startswith(p) for p in ALLOWED_PREFIXES):
        raise ValueError(f"Path tidak diizinkan: {rel_path}")
    target = (REPO_ROOT / clean).resolve()
    if not str(target).startswith(str(REPO_ROOT)):
        raise ValueError("Path di luar root repo")
    return target


def rebuild_manifest() -> dict:
    subprocess.check_call([sys.executable, str(REPO_ROOT / "tools" / "export_studio_manifest.py"), str(REPO_ROOT)])
    mpath = REPO_ROOT / "web-studio" / "data" / "manifest.json"
    return json.loads(mpath.read_text(encoding="utf-8")).get("summary", {})


class StudioHandler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(REPO_ROOT), **kwargs)

    def _send_json(self, status: int, payload: dict) -> None:
        raw = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(raw)

    def do_GET(self) -> None:
        if self.path == "/api/health":
            self._send_json(200, {"ok": True, "mode": "local-termux", "repo": str(REPO_ROOT)})
            return
        super().do_GET()

    def do_POST(self) -> None:
        length = int(self.headers.get("Content-Length", "0"))
        body = self.rfile.read(length) if length > 0 else b""

        try:
            if self.path == "/api/rebuild-manifest":
                summary = rebuild_manifest()
                self._send_json(200, {"ok": True, "summary": summary})
                return

            if self.path == "/api/save-json":
                req = json.loads(body.decode("utf-8"))
                target = safe_repo_path(req["target_path"])
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_text(json.dumps(req["data"], indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
                summary = rebuild_manifest()
                self._send_json(200, {"ok": True, "saved": str(target.relative_to(REPO_ROOT)), "summary": summary})
                return

            if self.path == "/api/save-glb":
                ctype = self.headers.get("Content-Type", "")
                raw_msg = f"Content-Type: {ctype}\r\nMIME-Version: 1.0\r\n\r\n".encode("utf-8") + body
                msg = email.parser.BytesParser().parsebytes(raw_msg)
                file_bytes = None
                target_rel = None
                for part in msg.walk():
                    cd = part.get("Content-Disposition", "")
                    if 'name="file"' in cd:
                        file_bytes = part.get_payload(decode=True)
                    elif 'name="target_path"' in cd:
                        target_rel = part.get_payload(decode=True).decode("utf-8").strip()
                if not file_bytes or not target_rel:
                    self._send_json(400, {"ok": False, "error": "Field file dan target_path wajib diisi"})
                    return
                target = safe_repo_path(target_rel)
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(file_bytes)
                summary = rebuild_manifest()
                self._send_json(200, {"ok": True, "saved": str(target.relative_to(REPO_ROOT)), "size_kb": round(len(file_bytes) / 1024, 1), "summary": summary})
                return

            self._send_json(404, {"ok": False, "error": "Endpoint tidak ditemukan"})
        except Exception as exc:
            self._send_json(400, {"ok": False, "error": str(exc)})


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=8080)
    args = parser.parse_args()

    os.chdir(REPO_ROOT)
    server = ThreadingHTTPServer((args.host, args.port), StudioHandler)
    print(f"[3D Ludo Studio] Server + Local Save API aktif di http://{args.host}:{args.port}/web-studio/", flush=True)
    server.serve_forever()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
