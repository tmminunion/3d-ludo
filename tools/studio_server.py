#!/usr/bin/env python3
"""
3D Ludo Studio — Local Termux Server, Save API & Live DLC Publisher
Menyajikan file statis repo ~/3d-ludo sekaligus endpoint API untuk menyimpan
hasil edit .glb/.json ke repo dan mempublikasikan langsung ke server DLC
3D Ludo (https://thecuptip.nufat.id/api/dlc).

Jalankan dari root repo 3d-ludo:
    python3 tools/studio_server.py --port 8080
"""

from __future__ import annotations

import argparse
import email.parser
import hashlib
import json
import os
import re
import subprocess
import sys
import urllib.error
import urllib.request
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path


REPO_ROOT = Path(__file__).resolve().parent.parent
ALLOWED_PREFIXES = (
    "assets/pawns/",
    "modes/ludo/boards/",
    "web-studio/data/presets/",
    "dlc/ludo/",
    "dlc/pawns/",
)
RAW_GITHUB_BASE = "https://raw.githubusercontent.com/tmminunion/3d-ludo/main"
SLUG_RE = re.compile(r"^[a-z0-9][a-z0-9_-]{1,62}$")


def get_dlc_base_url() -> str:
    return (os.environ.get("THECUPTIP_RANKING_URL") or "https://thecuptip.nufat.id").rstrip("/")


def get_admin_key() -> str:
    return (os.environ.get("THECUPTIP_ADMIN_KEY") or os.environ.get("RANKING_ADMIN_KEY") or "").strip()


def safe_repo_path(rel_path: str) -> Path:
    clean = rel_path.strip().lstrip("/").replace("\\", "/")
    if ".." in clean or not any(clean.startswith(p) for p in ALLOWED_PREFIXES):
        raise ValueError(f"Path tidak diizinkan: {rel_path}")
    target = (REPO_ROOT / clean).resolve()
    if not str(target).startswith(str(REPO_ROOT)):
        raise ValueError("Path di luar root repo")
    return target


def sanitize_slug(raw_id: str) -> str:
    slug = re.sub(r"[^a-z0-9_]+", "_", (raw_id or "").strip().lower()).strip("_")
    if not slug or not SLUG_RE.match(slug):
        raise ValueError("ID DLC harus berupa huruf kecil/angka/underscore (min 2 karakter), misal: pulau_senja")
    return slug


def rebuild_manifest() -> dict:
    subprocess.check_call([sys.executable, str(REPO_ROOT / "tools" / "export_studio_manifest.py"), str(REPO_ROOT)])
    mpath = REPO_ROOT / "web-studio" / "data" / "manifest.json"
    return json.loads(mpath.read_text(encoding="utf-8")).get("summary", {})


def fetch_live_dlc_list() -> list[dict]:
    url = f"{get_dlc_base_url()}/api/dlc?game=ludo3d"
    req = urllib.request.Request(url, headers={"Accept": "application/json", "User-Agent": "3DLudoStudio/1.0"})
    with urllib.request.urlopen(req, timeout=20) as resp:
        data = json.loads(resp.read().decode("utf-8"))
        return data.get("packages", []) if isinstance(data, dict) else []


def git_commit_and_push(rel_path: str, commit_msg: str) -> dict:
    subprocess.check_call(["git", "add", rel_path], cwd=str(REPO_ROOT))
    diff_res = subprocess.run(["git", "diff", "--cached", "--quiet", "--", rel_path], cwd=str(REPO_ROOT))
    committed = False
    if diff_res.returncode != 0:
        subprocess.check_call(["git", "commit", "-m", commit_msg, "--", rel_path], cwd=str(REPO_ROOT))
        committed = True
    push_res = subprocess.run(
        ["git", "push", "origin", "main"],
        cwd=str(REPO_ROOT),
        capture_output=True,
        text=True,
        timeout=90,
    )
    if push_res.returncode != 0:
        err_msg = (push_res.stderr or push_res.stdout or "git push gagal").strip()
        raise RuntimeError(f"Gagal push file DLC ke GitHub: {err_msg}")
    return {"committed": committed, "pushed": True}


def upsert_dlc_to_server(payload: dict, admin_key: str) -> dict:
    url = f"{get_dlc_base_url()}/api/dlc"
    raw = json.dumps(payload, ensure_ascii=False).encode("utf-8")
    req = urllib.request.Request(
        url,
        data=raw,
        method="POST",
        headers={
            "Content-Type": "application/json; charset=utf-8",
            "Accept": "application/json",
            "X-Admin-Key": admin_key,
            "User-Agent": "3DLudoStudio/1.0",
        },
    )
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            text = resp.read().decode("utf-8", errors="replace")
            try:
                return json.loads(text)
            except Exception:
                return {"raw": text}
    except urllib.error.HTTPError as exc:
        err_body = exc.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"Server DLC menolak ({exc.code}): {err_body[:240]}") from exc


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

    def _parse_multipart(self, body: bytes) -> tuple[dict[str, str], dict[str, bytes]]:
        ctype = self.headers.get("Content-Type", "")
        raw_msg = f"Content-Type: {ctype}\r\nMIME-Version: 1.0\r\n\r\n".encode("utf-8") + body
        msg = email.parser.BytesParser().parsebytes(raw_msg)
        fields: dict[str, str] = {}
        files: dict[str, bytes] = {}
        for part in msg.walk():
            cd = part.get("Content-Disposition", "")
            m = re.search(r'name="([^"]+)"', cd)
            if not m:
                continue
            name = m.group(1)
            payload = part.get_payload(decode=True) or b""
            if "filename=" in cd:
                files[name] = payload
            else:
                fields[name] = payload.decode("utf-8", errors="replace").strip()
        return fields, files

    def do_GET(self) -> None:
        if self.path == "/api/health":
            self._send_json(
                200,
                {
                    "ok": True,
                    "mode": "local-termux",
                    "repo": str(REPO_ROOT),
                    "dlc_ready": bool(get_admin_key()),
                    "dlc_server": get_dlc_base_url(),
                },
            )
            return

        if self.path == "/api/dlc-list":
            try:
                pkgs = fetch_live_dlc_list()
                self._send_json(200, {"ok": True, "packages": pkgs})
            except Exception as exc:
                self._send_json(502, {"ok": False, "error": str(exc)})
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
                fields, files = self._parse_multipart(body)
                file_bytes = files.get("file")
                target_rel = fields.get("target_path", "")
                if not file_bytes or not target_rel:
                    self._send_json(400, {"ok": False, "error": "Field file dan target_path wajib diisi"})
                    return
                target = safe_repo_path(target_rel)
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(file_bytes)
                summary = rebuild_manifest()
                self._send_json(
                    200,
                    {
                        "ok": True,
                        "saved": str(target.relative_to(REPO_ROOT)),
                        "size_kb": round(len(file_bytes) / 1024, 1),
                        "summary": summary,
                    },
                )
                return

            if self.path == "/api/publish-dlc":
                ctype = self.headers.get("Content-Type", "")
                file_bytes: bytes | None = None
                if "multipart/form-data" in ctype:
                    fields, files = self._parse_multipart(body)
                    meta = fields
                    file_bytes = files.get("file")
                else:
                    meta = json.loads(body.decode("utf-8"))

                kind = str(meta.get("kind", "")).strip().lower()
                if kind not in ("ludo", "pawn"):
                    self._send_json(400, {"ok": False, "error": "kind harus 'ludo' atau 'pawn'"})
                    return

                dlc_id = sanitize_slug(str(meta.get("id", "")))
                title = str(meta.get("title", "")).strip() or dlc_id.replace("_", " ").title()
                description = str(meta.get("description", "")).strip()
                unlock_type = str(meta.get("unlock_type", "free")).strip().lower()
                if unlock_type not in ("free", "shop", "timed", "battlepass", "mission", "rank"):
                    unlock_type = "free"
                cost_vp = max(0, int(meta.get("cost_vp") or 0))
                req_val = meta.get("required", False)
                required = req_val in (True, "true", "1", 1, "yes")
                act_val = meta.get("active", True)
                active = act_val not in (False, "false", "0", 0, "no")
                thumb_url = str(meta.get("thumb_url", "")).strip()

                admin_key = get_admin_key() or str(meta.get("admin_key", "")).strip()
                if not admin_key:
                    self._send_json(
                        400,
                        {
                            "ok": False,
                            "error": "Admin key server DLC belum tersedia di environment Termux (THECUPTIP_ADMIN_KEY).",
                        },
                    )
                    return

                version = int(meta.get("version") or 0)
                if version <= 0:
                    try:
                        existing = next((p for p in fetch_live_dlc_list() if p.get("id") == dlc_id), None)
                        version = int(existing.get("version", 0)) + 1 if existing else 1
                    except Exception:
                        version = 1

                if kind == "ludo":
                    data_obj = meta.get("data")
                    if isinstance(data_obj, str):
                        data_obj = json.loads(data_obj)
                    if not isinstance(data_obj, dict):
                        self._send_json(400, {"ok": False, "error": "Data JSON papan (data) wajib berupa objek"})
                        return
                    data_obj["id"] = dlc_id
                    if title:
                        data_obj["title"] = title
                    file_bytes = (json.dumps(data_obj, indent=2, ensure_ascii=False) + "\n").encode("utf-8")
                    rel_path = f"dlc/ludo/{dlc_id}.json"
                else:
                    if not file_bytes or len(file_bytes) < 16:
                        self._send_json(400, {"ok": False, "error": "File .glb pion tidak valid atau kosong"})
                        return
                    rel_path = f"dlc/pawns/{dlc_id}.glb"

                target = safe_repo_path(rel_path)
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(file_bytes)

                sha256_hex = hashlib.sha256(file_bytes).hexdigest()
                size_bytes = len(file_bytes)
                public_url = f"{RAW_GITHUB_BASE}/{rel_path}"

                git_info = git_commit_and_push(rel_path, f"dlc({kind}): publish {dlc_id} v{version}")

                upsert_payload = {
                    "action": "upsert",
                    "id": dlc_id,
                    "title": title,
                    "description": description or f"DLC {kind} {title} (dari 3D Ludo Studio)",
                    "kind": kind,
                    "version": version,
                    "url": public_url,
                    "sha256": sha256_hex,
                    "size_bytes": size_bytes,
                    "required": 1 if required else 0,
                    "active": 1 if active else 0,
                    "unlock_type": unlock_type,
                    "cost_vp": cost_vp if unlock_type == "shop" else 0,
                    "target_games": "ludo3d",
                }
                if thumb_url:
                    upsert_payload["thumb_url"] = thumb_url

                server_resp = upsert_dlc_to_server(upsert_payload, admin_key)

                self._send_json(
                    200,
                    {
                        "ok": True,
                        "id": dlc_id,
                        "title": title,
                        "kind": kind,
                        "version": version,
                        "saved": rel_path,
                        "url": public_url,
                        "sha256": sha256_hex,
                        "size_bytes": size_bytes,
                        "size_kb": round(size_bytes / 1024, 1),
                        "git": git_info,
                        "server": server_resp,
                    },
                )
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
    print(f"[3D Ludo Studio] Server + Local Save & DLC Publish API aktif di http://{args.host}:{args.port}/web-studio/", flush=True)
    server.serve_forever()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
