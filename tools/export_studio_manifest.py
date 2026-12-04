#!/usr/bin/env python3
"""
3D Ludo Studio — Manifest & GLB Technical Audit Generator (Fase 1)
Membaca scripts/PawnCatalog.gd, assets/pawns/*.glb, assets/avatars/*.png,
dan file/folder DLC di repo 3d-ludo, lalu menulis web-studio/data/manifest.json.

Jalankan dari root repo 3d-ludo:
    python3 tools/export_studio_manifest.py
"""

from __future__ import annotations

import datetime
import glob
import json
import math
import os
import re
import struct
import sys
from pathlib import Path
from typing import Any


TARGET_HEIGHT = 1.35
HEIGHT_TOLERANCE = 0.08
YMIN_TOLERANCE = 0.03
MIN_TRIANGLES_WARN = 1000


def parse_glb_metrics(glb_path: Path) -> dict[str, Any]:
    """Parse glTF 2.0 binary (.glb) JSON chunk without external dependencies."""
    info: dict[str, Any] = {
        "exists": glb_path.exists(),
        "size_kb": 0.0,
        "triangles": 0,
        "meshes": 0,
        "materials": 0,
        "bbox": {"w": 0.0, "h": 0.0, "d": 0.0, "ymin": 0.0, "ymax": 0.0},
    }
    if not glb_path.exists():
        return info

    raw = glb_path.read_bytes()
    info["size_kb"] = round(len(raw) / 1024.0, 1)

    if len(raw) < 20 or raw[:4] != b"glTF":
        return info

    chunk_len, chunk_type = struct.unpack_from("<II", raw, 12)
    if chunk_type != 0x4E4F534A:  # JSON
        return info

    try:
        gltf = json.loads(raw[20 : 20 + chunk_len].decode("utf-8"))
    except Exception:
        return info

    accessors = gltf.get("accessors", [])
    meshes = gltf.get("meshes", [])
    materials = gltf.get("materials", [])
    info["meshes"] = len(meshes)
    info["materials"] = len(materials)

    total_tris = 0
    gmin = [math.inf, math.inf, math.inf]
    gmax = [-math.inf, -math.inf, -math.inf]

    for mesh in meshes:
        for prim in mesh.get("primitives", []):
            mode = prim.get("mode", 4)
            if "indices" in prim and prim["indices"] < len(accessors):
                cnt = accessors[prim["indices"]].get("count", 0)
            else:
                pos_idx = prim.get("attributes", {}).get("POSITION")
                cnt = (
                    accessors[pos_idx].get("count", 0)
                    if pos_idx is not None and pos_idx < len(accessors)
                    else 0
                )
            if mode == 4:
                total_tris += cnt // 3
            elif mode in (5, 6) and cnt >= 3:
                total_tris += cnt - 2

            pos_idx = prim.get("attributes", {}).get("POSITION")
            if pos_idx is not None and pos_idx < len(accessors):
                acc = accessors[pos_idx]
                mn = acc.get("min")
                mx = acc.get("max")
                if mn and mx and len(mn) == 3 and len(mx) == 3:
                    for axis in range(3):
                        gmin[axis] = min(gmin[axis], float(mn[axis]))
                        gmax[axis] = max(gmax[axis], float(mx[axis]))

    info["triangles"] = int(total_tris)
    if gmin[0] != math.inf:
        info["bbox"] = {
            "w": round(gmax[0] - gmin[0], 3),
            "h": round(gmax[1] - gmin[1], 3),
            "d": round(gmax[2] - gmin[2], 3),
            "ymin": round(gmin[1], 3),
            "ymax": round(gmax[1], 3),
        }
    return info


def parse_pawn_catalog(catalog_path: Path) -> list[dict[str, Any]]:
    """Extract CORE_PAWNS dictionary entries from scripts/PawnCatalog.gd."""
    if not catalog_path.exists():
        return []

    src = catalog_path.read_text(encoding="utf-8")
    entries: list[dict[str, Any]] = []

    # Match each { ... } block inside CORE_PAWNS
    m_arr = re.search(r"const\s+CORE_PAWNS[^=]*=\s*\[(.*?)\n\]", src, re.S)
    body = m_arr.group(1) if m_arr else src

    for block in re.findall(r"\{([^{}]+)\}", body, re.S):
        entry: dict[str, Any] = {}
        for key in ("id", "name", "desc", "rarity", "source", "glb_path", "thumb_path"):
            km = re.search(rf'"{key}"\s*:\s*"([^"]*)"', block)
            if km:
                entry[key] = km.group(1)
        for key in ("scale", "rot_y"):
            km = re.search(rf'"{key}"\s*:\s*(-?[0-9]+(?:\.[0-9]+)?)', block)
            if km:
                entry[key] = float(km.group(1))
        bm = re.search(r'"is_buddy"\s*:\s*(true|false)', block)
        if bm:
            entry["is_buddy"] = bm.group(1) == "true"

        if "id" in entry:
            entry.setdefault("scale", 1.0)
            entry.setdefault("rot_y", 0.0)
            entry.setdefault("rarity", "COMMON")
            entry.setdefault("source", "core")
            entry.setdefault("is_buddy", False)
            entries.append(entry)

    return entries


def discover_dlc_items(repo_root: Path) -> list[dict[str, Any]]:
    """Auto-discover DLC manifests, board packs, and DLC scripts/assets."""
    items: list[dict[str, Any]] = []
    seen_ids: set[str] = set()

    # 0. Built-in & modular Ludo boards in modes/ludo/boards/*.json
    for bp in sorted((repo_root / "modes" / "ludo" / "boards").glob("*.json")) if (repo_root / "modes" / "ludo" / "boards").exists() else []:
        rel = bp.relative_to(repo_root).as_posix()
        try:
            bdata = json.loads(bp.read_text(encoding="utf-8"))
        except Exception:
            continue
        item_id = str(bdata.get("id") or bp.stem)
        if item_id in seen_ids:
            continue
        seen_ids.add(item_id)
        thumb_rel = str(bdata.get("thumb") or bdata.get("thumb_path") or "").replace("res://", "")
        items.append(
            {
                "id": item_id,
                "name": str(bdata.get("title") or bdata.get("name") or item_id),
                "category": "ludo_board",
                "desc": str(bdata.get("subtitle") or bdata.get("desc") or ""),
                "version": str(bdata.get("version") or "1.0"),
                "size_kb": round(bp.stat().st_size / 1024.0, 1),
                "source_file": rel,
                "glb_url": "",
                "thumb_url": f"../{thumb_rel}" if thumb_rel else "",
                "status": "BUILTIN_BOARD",
            }
        )

    # 1. Look for JSON manifests related to DLC or boards
    for pattern in ("**/*dlc*.json", "**/*board*manifest*.json", "dlc/**/*.json"):
        for path_str in sorted(glob.glob(str(repo_root / pattern), recursive=True)):
            p = Path(path_str)
            rel = p.relative_to(repo_root).as_posix()
            if rel.startswith(("web-studio/", ".git/", "android/")):
                continue
            try:
                data = json.loads(p.read_text(encoding="utf-8"))
            except Exception:
                continue

            records = data if isinstance(data, list) else data.get("packs") or data.get("items") or data.get("boards") or [data]
            for idx, rec in enumerate(records):
                if not isinstance(rec, dict):
                    continue
                item_id = str(rec.get("id") or f"{p.stem}_{idx}")
                if item_id in seen_ids:
                    continue
                seen_ids.add(item_id)
                glb_rel = str(rec.get("glb_path") or rec.get("model") or "").replace("res://", "")
                thumb_rel = str(rec.get("thumb_path") or rec.get("thumbnail") or rec.get("icon") or "").replace("res://", "")
                items.append(
                    {
                        "id": item_id,
                        "name": str(rec.get("name") or rec.get("title") or item_id),
                        "category": str(rec.get("category") or rec.get("type") or "board_dlc"),
                        "desc": str(rec.get("desc") or rec.get("description") or ""),
                        "version": str(rec.get("version") or "1.0"),
                        "size_kb": round(float(rec.get("size_kb") or (p.stat().st_size / 1024.0)), 1),
                        "source_file": rel,
                        "glb_url": f"../{glb_rel}" if glb_rel else "",
                        "thumb_url": f"../{thumb_rel}" if thumb_rel else "",
                        "status": "MANIFEST",
                    }
                )

    # 2. Scan scripts for board themes / DLC definitions as fallback metadata
    for gd_path in sorted(repo_root.glob("scripts/*DLC*.gd")) + sorted(repo_root.glob("modes/ludo/*DLC*.gd")):
        rel = gd_path.relative_to(repo_root).as_posix()
        src = gd_path.read_text(encoding="utf-8", errors="ignore")
        for m in re.finditer(r'"id"\s*:\s*"([^"]+)"[^\}]{0,300}?"name"\s*:\s*"([^"]+)"', src, re.S):
            item_id, name = m.group(1), m.group(2)
            if item_id in seen_ids:
                continue
            seen_ids.add(item_id)
            items.append(
                {
                    "id": item_id,
                    "name": name,
                    "category": "dlc_catalog",
                    "desc": f"Terdeteksi dari {rel}",
                    "version": "1.0",
                    "size_kb": 0.0,
                    "source_file": rel,
                    "glb_url": "",
                    "thumb_url": "",
                    "status": "SCRIPT_DEF",
                }
            )

    return items


def build_manifest(repo_root: Path) -> dict[str, Any]:
    catalog_entries = parse_pawn_catalog(repo_root / "scripts" / "PawnCatalog.gd")

    pawns: list[dict[str, Any]] = []
    avatar_usage: dict[str, list[str]] = {}
    registered_glbs: set[str] = set()
    total_glb_kb = 0.0
    warn_count = 0

    for entry in catalog_entries:
        glb_rel = entry.get("glb_path", "").replace("res://", "")
        thumb_rel = entry.get("thumb_path", "").replace("res://", "")
        if glb_rel:
            registered_glbs.add(glb_rel)

        glb_abs = repo_root / glb_rel if glb_rel else Path("")
        thumb_abs = repo_root / thumb_rel if thumb_rel else Path("")
        metrics = parse_glb_metrics(glb_abs) if glb_rel else {"exists": False, "size_kb": 0.0, "triangles": 0, "meshes": 0, "materials": 0, "bbox": {"w": 0, "h": 0, "d": 0, "ymin": 0, "ymax": 0}}

        scale = float(entry.get("scale", 1.0))
        eff_h = round(metrics["bbox"]["h"] * scale, 3)
        eff_w = round(metrics["bbox"]["w"] * scale, 3)
        eff_d = round(metrics["bbox"]["d"] * scale, 3)
        eff_ymin = round(metrics["bbox"]["ymin"] * scale, 3)

        qa_notes: list[str] = []
        if not metrics["exists"]:
            qa_notes.append("File .glb tidak ditemukan")
        else:
            total_glb_kb += metrics["size_kb"]
            if eff_h > 0 and abs(eff_h - TARGET_HEIGHT) > HEIGHT_TOLERANCE:
                qa_notes.append(f"Tinggi efektif {eff_h} (target {TARGET_HEIGHT})")
            if abs(eff_ymin) > YMIN_TOLERANCE:
                qa_notes.append(f"Pivot Ymin {eff_ymin} (target 0.000)")
            if metrics["triangles"] < MIN_TRIANGLES_WARN:
                qa_notes.append(f"Low-poly ({metrics['triangles']} tris)")

        if thumb_rel and not thumb_abs.exists():
            qa_notes.append("Thumbnail tidak ditemukan")

        qa_status = "WARN" if qa_notes else "OK"
        if qa_status == "WARN":
            warn_count += 1

        if thumb_rel:
            avatar_usage.setdefault(thumb_rel, []).append(entry["id"])

        pawns.append(
            {
                "id": entry["id"],
                "name": entry.get("name", entry["id"]),
                "desc": entry.get("desc", ""),
                "rarity": entry.get("rarity", "COMMON"),
                "source": entry.get("source", "core"),
                "scale": scale,
                "rot_y": float(entry.get("rot_y", 0.0)),
                "is_buddy": bool(entry.get("is_buddy", False)),
                "glb_rel": glb_rel,
                "glb_url": f"../{glb_rel}" if glb_rel else "",
                "thumb_rel": thumb_rel,
                "thumb_url": f"../{thumb_rel}" if thumb_rel else "",
                "size_kb": metrics["size_kb"],
                "triangles": metrics["triangles"],
                "meshes": metrics["meshes"],
                "materials": metrics["materials"],
                "bbox_raw": metrics["bbox"],
                "bbox_effective": {"w": eff_w, "h": eff_h, "d": eff_d, "ymin": eff_ymin},
                "qa_status": qa_status,
                "qa_notes": qa_notes,
            }
        )

    # Check unregistered .glb files on disk
    all_disk_glbs = sorted(
        p.relative_to(repo_root).as_posix()
        for p in (repo_root / "assets").rglob("*.glb")
    ) if (repo_root / "assets").exists() else []
    unregistered_glbs = [g for g in all_disk_glbs if g not in registered_glbs]

    # Collect avatars
    avatars: list[dict[str, Any]] = []
    avatars_dir = repo_root / "assets" / "avatars"
    if avatars_dir.exists():
        for av in sorted(avatars_dir.glob("*.png")):
            rel = av.relative_to(repo_root).as_posix()
            avatars.append(
                {
                    "filename": av.name,
                    "rel_path": rel,
                    "url": f"../{rel}",
                    "size_kb": round(av.stat().st_size / 1024.0, 1),
                    "used_by": avatar_usage.get(rel, []),
                }
            )

    dlc_items = discover_dlc_items(repo_root)

    sorted_by_size = sorted([p for p in pawns if p["size_kb"] > 0], key=lambda x: x["size_kb"])
    summary = {
        "total_pawns": len(pawns),
        "total_glbs_on_disk": len(all_disk_glbs),
        "unregistered_glbs": unregistered_glbs,
        "total_glb_mb": round(total_glb_kb / 1024.0, 2),
        "qa_ok": len(pawns) - warn_count,
        "qa_warn": warn_count,
        "total_avatars": len(avatars),
        "total_dlc": len(dlc_items),
        "lightest_pawn": sorted_by_size[0]["id"] if sorted_by_size else None,
        "heaviest_pawn": sorted_by_size[-1]["id"] if sorted_by_size else None,
        "target_height": TARGET_HEIGHT,
    }

    return {
        "schema_version": "1.0.0",
        "generated_at": datetime.datetime.now(datetime.timezone.utc).isoformat(),
        "project": "3D Ludo",
        "summary": summary,
        "pawns": pawns,
        "dlc": dlc_items,
        "avatars": avatars,
    }


def main() -> int:
    repo_root = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else Path(__file__).resolve().parents[1].resolve()
    manifest = build_manifest(repo_root)

    out_path = repo_root / "web-studio" / "data" / "manifest.json"
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(manifest, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    s = manifest["summary"]
    print(
        f"[3D Ludo Studio] Manifest ditulis ke {out_path}\n"
        f"  Pion terdaftar : {s['total_pawns']} (OK: {s['qa_ok']}, WARN: {s['qa_warn']})\n"
        f"  Total .glb     : {s['total_glbs_on_disk']} ({s['total_glb_mb']} MB)\n"
        f"  DLC terdeteksi : {s['total_dlc']} | Avatar: {s['total_avatars']}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
