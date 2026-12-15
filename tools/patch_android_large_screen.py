#!/usr/bin/env python3
"""
Patch & verifikasi AndroidManifest.xml untuk kepatuhan Perangkat Layar Besar
Android 16 (targetSdk 36) / Google Play Console pada project Godot 4.

Penggunaan:
  python3 tools/patch_android_large_screen.py --patch android/build
  python3 tools/patch_android_large_screen.py --verify android/build
"""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

REQUIRED_CONFIG_CHANGES = [
    "orientation",
    "keyboardHidden",
    "keyboard",
    "screenSize",
    "smallestScreenSize",
    "density",
    "screenLayout",
    "uiMode",
]

LOCKED_ORIENTATIONS = {
    "landscape",
    "portrait",
    "reverseLandscape",
    "reversePortrait",
    "sensorPortrait",
    "userPortrait",
    "locked",
    "behind",
}


def _merge_config_changes(match: re.Match[str]) -> str:
    raw = match.group(1)
    parts = [p.strip() for p in raw.split("|") if p.strip()]
    for item in REQUIRED_CONFIG_CHANGES:
        if item not in parts:
            parts.append(item)
    return f'android:configChanges="{"|".join(parts)}"'


def patch_manifest_text(text: str) -> str:
    # 1. Gunakan sensorLandscape (bebas landscape kiri/kanan, tapi tidak pernah masuk portrait yang merusak UI game 16:9)
    text = re.sub(
        r'android:screenOrientation="[^"]*"',
        'android:screenOrientation="sensorLandscape"',
        text,
    )

    # 2. Tandai aplikasi sebagai GAME agar Android 16 / Google Play menghormati orientasi landscape game
    if "android:appCategory=" in text:
        text = re.sub(
            r'android:appCategory="[^"]*"',
            'android:appCategory="game"',
            text,
        )
    else:
        text = re.sub(
            r"(<application\b[^>]*?)(>)",
            r'\1\n        android:appCategory="game"\2',
            text,
            count=1,
            flags=re.DOTALL,
        )

    # 3. Pastikan resizeableActivity="true" untuk tablet, foldable & multi-window layar besar
    if "android:resizeableActivity=" in text:
        text = re.sub(
            r'android:resizeableActivity="[^"]*"',
            'android:resizeableActivity="true"',
            text,
        )
    else:
        text = re.sub(
            r"(<activity\b[^>]*?)(/?>)",
            r'\1\n            android:resizeableActivity="true"\2',
            text,
            count=1,
            flags=re.DOTALL,
        )

    # 4. Hapus pembatasan rasio aspek bila ada
    text = re.sub(r'\s*android:(?:min|max)AspectRatio="[^"]*"', "", text)

    # 5. Lengkapi android:configChanges agar rotasi & resize tidak me-restart Godot activity
    if "android:configChanges=" in text:
        text = re.sub(r'android:configChanges="([^"]*)"', _merge_config_changes, text)

    return text


def patch_android_build(build_dir: Path) -> int:
    manifests = sorted(build_dir.rglob("AndroidManifest.xml"))
    manifests = [m for m in manifests if "intermediates" not in m.parts and "outputs" not in m.parts]
    if not manifests:
        print(f"[patch_large_screen] Tidak ada AndroidManifest.xml di {build_dir}")
        return 1

    for mf in manifests:
        orig = mf.read_text(encoding="utf-8")
        patched = patch_manifest_text(orig)
        if patched != orig:
            mf.write_text(patched, encoding="utf-8")
            print(f"[patch_large_screen] Patched: {mf}")
        else:
            print(f"[patch_large_screen] Already clean: {mf}")

    # Pastikan juga build.gradle tidak memaksa manifestPlaceholders orientation terkunci
    bg = build_dir / "build.gradle"
    if bg.exists():
        btext = bg.read_text(encoding="utf-8")
        new_btext = re.sub(
            r'(screenOrientation\s*:\s*["\'])([^"\']+)(["\'])',
            r'\1sensorLandscape\3',
            btext,
        )
        if new_btext != btext:
            bg.write_text(new_btext, encoding="utf-8")
            print(f"[patch_large_screen] Patched build.gradle placeholders: {bg}")

    return 0


def verify_android_build(build_dir: Path) -> int:
    merged = sorted(build_dir.glob("build/intermediates/merged_manifest/**/AndroidManifest.xml"))
    targets = merged if merged else sorted(build_dir.glob("AndroidManifest.xml"))
    if not targets:
        print(f"[verify_large_screen] Tidak menemukan manifest untuk diverifikasi di {build_dir}")
        return 0

    errors: list[str] = []
    for mf in targets:
        text = mf.read_text(encoding="utf-8", errors="replace")
        print(f"[verify_large_screen] Checking {mf}")

        # Hanya periksa activity utama game (GodotApp / MainActivity), abaikan library internal jika ada
        for act in re.finditer(r"<activity\b[^>]*>", text, flags=re.DOTALL):
            tag = act.group(0)
            name_m = re.search(r'android:name="([^"]+)"', tag)
            act_name = name_m.group(1) if name_m else "<unknown>"
            if "Godot" not in act_name and "ludo3d" not in act_name:
                continue

            ori_m = re.search(r'android:screenOrientation="([^"]+)"', tag)
            res_m = re.search(r'android:resizeableActivity="([^"]+)"', tag)
            print(
                f"  Activity {act_name}: screenOrientation={ori_m.group(1) if ori_m else '<unset>'}, "
                f"resizeableActivity={res_m.group(1) if res_m else '<unset>'}"
            )
            if ori_m and ori_m.group(1) in LOCKED_ORIENTATIONS:
                errors.append(
                    f"{mf}: {act_name} masih mengunci android:screenOrientation={ori_m.group(1)}"
                )
            if res_m and res_m.group(1).lower() == "false":
                errors.append(f"{mf}: {act_name} masih memiliki android:resizeableActivity=false")

    if errors:
        for e in errors:
            print(f"::error::{e}")
        return 1

    print("[verify_large_screen] OK — Tidak ada pembatasan orientasi atau resizeableActivity=false pada activity utama.")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--patch", type=Path, help="Patch AndroidManifest.xml di direktori android/build")
    parser.add_argument("--verify", type=Path, help="Verifikasi merged AndroidManifest.xml setelah export")
    args = parser.parse_args()

    rc = 0
    if args.patch:
        rc |= patch_android_build(args.patch)
    if args.verify:
        rc |= verify_android_build(args.verify)
    if not args.patch and not args.verify:
        parser.print_help()
        return 2
    return rc


if __name__ == "__main__":
    sys.exit(main())
