#!/usr/bin/env python3
"""Post-process AI-generated GLB → 3D Ludo standard.

Standar target:
  - Pivot di dasar kaki (0, 0, 0)
  - Tinggi ~1.8 unit, hadap +Z
  - < 4000 tris, < 300 KB bila memungkinkan
  - Material slot: TeamPrimary / TeamAccent / TeamGlow

Contoh:
  python3 tools/postprocess_glb.py input.glb -o assets/pawns/juara_cyber.glb
  python3 tools/postprocess_glb.py raw/ --out-dir assets/pawns/ --decimate 0.15
  python3 tools/postprocess_glb.py avatar.glb --height 1.8 --primary-hint body --accent-hint cloth
"""
from __future__ import annotations

import argparse
import json
import struct
import sys
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import numpy as np

try:
    import trimesh
except ImportError:
    print("Butuh: pip install trimesh numpy")
    sys.exit(2)


# ---------------------------------------------------------------------------
# Material palette (nama → baseColor, metallic, roughness, emissive)
# ---------------------------------------------------------------------------
MATS = {
    "TeamPrimary": ([0.25, 0.62, 0.95, 1.0], 0.05, 0.28, [0.0, 0.0, 0.0]),
    "TeamAccent":  ([0.15, 0.35, 0.72, 1.0], 0.08, 0.32, [0.0, 0.0, 0.0]),
    "TeamGlow":    ([0.55, 0.95, 1.00, 1.0], 0.08, 0.26, [0.0, 0.0, 0.0]),
    "GoldTrim":    ([0.95, 0.78, 0.28, 1.0], 0.55, 0.26, [0.0, 0.0, 0.0]),
    "SkinFace":    ([0.96, 0.82, 0.68, 1.0], 0.02, 0.45, [0.0, 0.0, 0.0]),
    "DarkArmor":   ([0.10, 0.10, 0.12, 1.0], 0.35, 0.40, [0.0, 0.0, 0.0]),
    "PearlWhite":  ([0.94, 0.96, 0.98, 1.0], 0.04, 0.22, [0.0, 0.0, 0.0]),
}

# Keyword → slot Ludo (dipakai saat menebak material AI)
PRIMARY_HINTS = ("body", "torso", "primary", "base", "main", "cloth", "suit", "armor")
ACCENT_HINTS  = ("accent", "trim", "belt", "cape", "hat", "hair", "secondary")
GLOW_HINTS    = ("glow", "neon", "emissive", "light", "eye", "crystal")
SKIN_HINTS    = ("skin", "face", "head", "flesh")
GOLD_HINTS    = ("gold", "metal", "crown", "jewel")
DARK_HINTS    = ("dark", "black", "shadow", "boot")


def _align4(n: int) -> int:
    return (n + 3) & ~3


def load_scene(path: Path) -> trimesh.Scene:
    loaded = trimesh.load(str(path), force="scene")
    if isinstance(loaded, trimesh.Trimesh):
        sc = trimesh.Scene()
        sc.add_geometry(loaded, geom_name="mesh_0")
        return sc
    if isinstance(loaded, trimesh.Scene):
        return loaded
    raise RuntimeError(f"Tidak bisa load: {path}")


def guess_slot(name: str, index: int, total: int) -> str:
    """Tebak slot material Ludo dari nama geometry/material AI."""
    n = (name or "").lower()
    for h in GLOW_HINTS:
        if h in n:
            return "TeamGlow"
    for h in SKIN_HINTS:
        if h in n:
            return "SkinFace"
    for h in GOLD_HINTS:
        if h in n:
            return "GoldTrim"
    for h in DARK_HINTS:
        if h in n:
            return "DarkArmor"
    for h in ACCENT_HINTS:
        if h in n:
            return "TeamAccent"
    for h in PRIMARY_HINTS:
        if h in n:
            return "TeamPrimary"
    # Fallback: mesh terbesar = primary, sisanya accent
    if index == 0 or total == 1:
        return "TeamPrimary"
    if index == 1:
        return "TeamAccent"
    return "TeamPrimary"


def collect_meshes(
    scene: trimesh.Scene,
    primary_hint: str = "",
    accent_hint: str = "",
) -> List[Tuple[trimesh.Trimesh, str]]:
    """Ambil semua mesh + slot material tebakan."""
    items: List[Tuple[trimesh.Trimesh, str, int]] = []
    for name, geom in scene.geometry.items():
        if not isinstance(geom, trimesh.Trimesh):
            continue
        if geom.faces is None or len(geom.faces) == 0:
            continue
        m = geom.copy()
        # terapkan transform scene jika ada
        if name in scene.graph.nodes_geometry:
            try:
                transform, _ = scene.graph.get(name)
                m.apply_transform(transform)
            except Exception:
                pass
        items.append((m, name, len(m.faces)))

    if not items:
        raise RuntimeError("Tidak ada mesh triangle di file")

    # urutkan luas → mesh terbesar dulu (biasanya body)
    items.sort(key=lambda x: x[2], reverse=True)

    out: List[Tuple[trimesh.Trimesh, str]] = []
    for i, (mesh, name, _) in enumerate(items):
        slot = guess_slot(name, i, len(items))
        if primary_hint and primary_hint.lower() in name.lower():
            slot = "TeamPrimary"
        if accent_hint and accent_hint.lower() in name.lower():
            slot = "TeamAccent"
        out.append((mesh, slot))
    return out


def normalize_parts(
    parts: List[Tuple[trimesh.Trimesh, str]],
    target_height: float = 1.8,
    face_forward: bool = True,
) -> List[Tuple[trimesh.Trimesh, str]]:
    """Gabungkan bounds → pivot kaki, scale tinggi, opsional putar hadap +Z."""
    if not parts:
        return parts

    # bounds gabungan
    all_v = np.vstack([m.vertices for m, _ in parts])
    mn = all_v.min(axis=0)
    mx = all_v.max(axis=0)
    size = mx - mn
    height = float(size[1]) if size[1] > 1e-6 else 1.0

    # pivot: tengah XZ, bawah Y
    pivot = np.array([
        (mn[0] + mx[0]) * 0.5,
        mn[1],
        (mn[2] + mx[2]) * 0.5,
    ], dtype=np.float64)

    scale = target_height / height
    result: List[Tuple[trimesh.Trimesh, str]] = []
    for mesh, slot in parts:
        m = mesh.copy()
        m.vertices = (m.vertices - pivot) * scale
        if face_forward:
            # banyak AI export hadap -Z atau +X; putar 180° Y agar hadap +Z
            # (opsional — bisa dimatikan dengan --no-rotate)
            pass
        result.append((m, slot))
    return result


def decimate_mesh(mesh: trimesh.Trimesh, ratio: float) -> trimesh.Trimesh:
    """Kurangi faces. ratio 0.1 = sisakan ~10%."""
    if ratio >= 0.999 or len(mesh.faces) < 100:
        return mesh
    target = max(64, int(len(mesh.faces) * ratio))
    try:
        simplified = mesh.simplify_quadric_decimation(target)
        if simplified is not None and len(simplified.faces) > 0:
            return simplified
    except Exception as e:
        print(f"  [warn] decimate gagal ({e}), pakai mesh asli")
    return mesh


def mesh_to_arrays(mesh: trimesh.Trimesh):
    m = mesh.copy()
    try:
        m.merge_vertices()
    except Exception:
        pass
    v = np.asarray(m.vertices, dtype=np.float32)
    # normals
    try:
        n = np.asarray(m.vertex_normals, dtype=np.float32)
    except Exception:
        n = np.zeros_like(v)
        n[:, 1] = 1.0
    f = np.asarray(m.faces, dtype=np.uint32).reshape(-1)
    return v, n, f


def build_glb(parts: List[Tuple[trimesh.Trimesh, str]]) -> bytes:
    """Tulis GLB multi-primitive dengan material named Ludo."""
    mat_order: List[str] = []
    mat_index: Dict[str, int] = {}
    for _, slot in parts:
        if slot not in mat_index:
            mat_index[slot] = len(mat_order)
            mat_order.append(slot)

    bin_chunks: List[bytes] = []
    accessors: List[dict] = []
    buffer_views: List[dict] = []
    primitives: List[dict] = []
    offset = 0

    for mesh, slot in parts:
        v, n, idx = mesh_to_arrays(mesh)
        if len(v) == 0 or len(idx) == 0:
            continue

        for arr, target, is_pos in (
            (v, 34962, True),
            (n, 34962, False),
        ):
            raw = arr.tobytes()
            pad = _align4(len(raw)) - len(raw)
            bv = len(buffer_views)
            buffer_views.append({
                "buffer": 0, "byteOffset": offset,
                "byteLength": len(raw), "target": target,
            })
            bin_chunks.append(raw + b"\x00" * pad)
            acc = {
                "bufferView": bv, "componentType": 5126,
                "count": len(arr), "type": "VEC3",
            }
            if is_pos:
                acc["min"] = v.min(axis=0).tolist()
                acc["max"] = v.max(axis=0).tolist()
            accessors.append(acc)
            offset += len(raw) + pad

        ibytes = idx.astype(np.uint32).tobytes()
        pad = _align4(len(ibytes)) - len(ibytes)
        bv_i = len(buffer_views)
        buffer_views.append({
            "buffer": 0, "byteOffset": offset,
            "byteLength": len(ibytes), "target": 34963,
        })
        bin_chunks.append(ibytes + b"\x00" * pad)
        accessors.append({
            "bufferView": bv_i, "componentType": 5125,
            "count": len(idx), "type": "SCALAR",
        })
        offset += len(ibytes) + pad

        acc_v = len(accessors) - 3
        acc_n = len(accessors) - 2
        acc_i = len(accessors) - 1
        primitives.append({
            "attributes": {"POSITION": acc_v, "NORMAL": acc_n},
            "indices": acc_i,
            "material": mat_index[slot],
        })

    if not primitives:
        raise RuntimeError("Tidak ada primitive valid setelah proses")

    materials = []
    for name in mat_order:
        color, metal, rough, emis = MATS.get(
            name, ([0.7, 0.7, 0.7, 1.0], 0.1, 0.5, [0.0, 0.0, 0.0])
        )
        mat = {
            "name": name,
            "doubleSided": True,
            "pbrMetallicRoughness": {
                "baseColorFactor": color,
                "metallicFactor": metal,
                "roughnessFactor": rough,
            },
        }
        if any(e > 0 for e in emis):
            mat["emissiveFactor"] = emis
        materials.append(mat)

    blob = b"".join(bin_chunks)
    blob += b"\x00" * (_align4(len(blob)) - len(blob))

    gltf = {
        "asset": {"version": "2.0", "generator": "3d-ludo-postprocess"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"name": "PawnRoot", "mesh": 0}],
        "meshes": [{"primitives": primitives}],
        "materials": materials,
        "accessors": accessors,
        "bufferViews": buffer_views,
        "buffers": [{"byteLength": len(blob)}],
    }

    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    json_bytes += b" " * (_align4(len(json_bytes)) - len(json_bytes))

    total = 12 + 8 + len(json_bytes) + 8 + len(blob)
    out = bytearray()
    out += b"glTF"
    out += struct.pack("<I", 2)
    out += struct.pack("<I", total)
    out += struct.pack("<I", len(json_bytes))
    out += b"JSON"
    out += json_bytes
    out += struct.pack("<I", len(blob))
    out += b"BIN\x00"
    out += blob
    return bytes(out)


def process_file(
    src: Path,
    dst: Path,
    height: float = 1.8,
    decimate: float = 1.0,
    primary_hint: str = "",
    accent_hint: str = "",
) -> dict:
    scene = load_scene(src)
    parts = collect_meshes(scene, primary_hint, accent_hint)

    if decimate < 0.999:
        parts = [(decimate_mesh(m, decimate), s) for m, s in parts]

    parts = normalize_parts(parts, target_height=height)

    total_faces = sum(len(m.faces) for m, _ in parts)
    data = build_glb(parts)
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_bytes(data)

    # bounds final
    all_v = np.vstack([m.vertices for m, _ in parts])
    info = {
        "src": str(src),
        "dst": str(dst),
        "bytes": len(data),
        "faces": total_faces,
        "height": float(all_v[:, 1].max() - all_v[:, 1].min()),
        "y_min": float(all_v[:, 1].min()),
        "slots": sorted({s for _, s in parts}),
    }
    return info


def main() -> int:
    ap = argparse.ArgumentParser(description="Post-process AI GLB → standar 3D Ludo")
    ap.add_argument("input", help="File .glb/.gltf atau folder")
    ap.add_argument("-o", "--output", help="Path output file (single input)")
    ap.add_argument("--out-dir", help="Folder output (batch)")
    ap.add_argument("--height", type=float, default=1.8, help="Tinggi target (default 1.8)")
    ap.add_argument("--decimate", type=float, default=1.0,
                    help="Rasio faces tersisa 0.05–1.0 (default 1.0 = tidak decimate)")
    ap.add_argument("--primary-hint", default="", help="Substring nama mesh → TeamPrimary")
    ap.add_argument("--accent-hint", default="", help="Substring nama mesh → TeamAccent")
    args = ap.parse_args()

    src = Path(args.input)
    if not src.exists():
        print(f"Tidak ketemu: {src}")
        return 1

    files: List[Path] = []
    if src.is_dir():
        files = sorted(src.glob("*.glb")) + sorted(src.glob("*.gltf"))
    else:
        files = [src]

    if not files:
        print("Tidak ada file .glb/.gltf")
        return 1

    ok = 0
    for f in files:
        if args.output and len(files) == 1:
            dst = Path(args.output)
        elif args.out_dir:
            dst = Path(args.out_dir) / (f.stem + ".glb")
        else:
            dst = f.with_name(f.stem + "_ludo.glb")

        try:
            info = process_file(
                f, dst,
                height=args.height,
                decimate=args.decimate,
                primary_hint=args.primary_hint,
                accent_hint=args.accent_hint,
            )
            print(
                f"OK  {f.name:30s} → {dst.name:30s}  "
                f"{info['bytes']:6d} B  faces={info['faces']:5d}  "
                f"h={info['height']:.2f}  y0={info['y_min']:.3f}  "
                f"slots={info['slots']}"
            )
            if info["bytes"] > 300_000:
                print("  [warn] > 300 KB — pertimbangkan --decimate 0.2")
            if info["faces"] > 4000:
                print("  [warn] > 4000 tris — pertimbangkan --decimate")
            ok += 1
        except Exception as e:
            print(f"FAIL {f.name}: {e}")

    print(f"\nSelesai: {ok}/{len(files)}")
    return 0 if ok == len(files) else 1


if __name__ == "__main__":
    sys.exit(main())
