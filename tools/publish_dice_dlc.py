#!/usr/bin/env python3
"""Stdlib-only publisher for 3D Ludo DLC via 3D Ludo Studio API."""

import argparse
import mimetypes
import os
import sys
import urllib.error
import urllib.request
import uuid


def build_multipart(fields: dict, files: list):
    boundary = f"----Ludo3DBoundary{uuid.uuid4().hex}"
    body = bytearray()

    for key, val in fields.items():
        body.extend(f"--{boundary}\r\n".encode("utf-8"))
        body.extend(f'Content-Disposition: form-data; name="{key}"\r\n\r\n'.encode("utf-8"))
        body.extend(str(val).encode("utf-8"))
        body.extend(b"\r\n")

    for field_name, file_path in files:
        filename = os.path.basename(file_path)
        ctype = mimetypes.guess_type(filename)[0] or "application/octet-stream"
        with open(file_path, "rb") as fh:
            data = fh.read()
        body.extend(f"--{boundary}\r\n".encode("utf-8"))
        body.extend(
            f'Content-Disposition: form-data; name="{field_name}"; filename="{filename}"\r\n'.encode("utf-8")
        )
        body.extend(f"Content-Type: {ctype}\r\n\r\n".encode("utf-8"))
        body.extend(data)
        body.extend(b"\r\n")

    body.extend(f"--{boundary}--\r\n".encode("utf-8"))
    return f"multipart/form-data; boundary={boundary}", bytes(body)


def main():
    p = argparse.ArgumentParser(description="Publish rendered 3D Ludo DLC asset to Studio API")
    p.add_argument("--kind", default="dice", choices=["dice", "pawn", "ludo"])
    p.add_argument("--id", required=True)
    p.add_argument("--title", required=True)
    p.add_argument("--json", required=True)
    p.add_argument("--thumb", default="")
    p.add_argument("--image", default="")
    args = p.parse_args()

    studio_url = os.environ.get("LUDO3D_STUDIO_URL", "https://3d-ludo-studio.vercel.app").rstrip("/")
    admin_key = os.environ.get("LUDO3D_ADMIN_KEY", "").strip()
    if not admin_key:
        print("[ERROR] LUDO3D_ADMIN_KEY belum diset di GitHub Secrets.", file=sys.stderr)
        sys.exit(1)

    asset_path = args.image if (args.image and os.path.isfile(args.image)) else args.json
    if not os.path.isfile(asset_path):
        print(f"[ERROR] File aset tidak ditemukan: {asset_path}", file=sys.stderr)
        sys.exit(1)

    fields = {"kind": args.kind, "id": args.id, "title": args.title}
    files = [("file", asset_path)]
    if args.thumb and os.path.isfile(args.thumb):
        files.append(("thumbnail", args.thumb))

    content_type, payload = build_multipart(fields, files)
    req = urllib.request.Request(
        f"{studio_url}/api/publish-dlc",
        data=payload,
        method="POST",
        headers={"Content-Type": content_type, "x-admin-key": admin_key},
    )

    try:
        with urllib.request.urlopen(req, timeout=60) as resp:
            print(f"[OK] Published ({resp.status}): {resp.read().decode('utf-8', errors='replace')}")
    except urllib.error.HTTPError as exc:
        print(f"[ERROR] HTTP {exc.code}: {exc.read().decode('utf-8', errors='replace')}", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
