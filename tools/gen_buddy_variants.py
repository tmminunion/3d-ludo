#!/usr/bin/env python3
"""Generate 3 Buddy-style chibi 3D pawn .glb variants:
1. buddy_barong.glb   — Buddy Barong (chibi Barong Bali)
2. buddy_celengan.glb — Buddy Celengan (chibi celengan koin emas)
3. buddy_salju.glb    — Buddy Salju (chibi manusia salju bertopi & syal)
"""
from __future__ import annotations

import json
import math
import struct
from pathlib import Path

import numpy as np
import trimesh
from trimesh.transformations import rotation_matrix

OUT = Path(__file__).resolve().parents[1] / "assets" / "pawns"

MATS = {
    "TeamPrimary":  ([0.22, 0.58, 0.94, 1.0], 0.08, 0.28, [0, 0, 0]),
    "TeamAccent":   ([0.14, 0.34, 0.72, 1.0], 0.10, 0.32, [0, 0, 0]),
    "TeamGlow":     ([0.45, 0.92, 1.00, 1.0], 0.04, 0.16, [0.22, 0.78, 1.00]),
    "GoldTrim":     ([0.96, 0.78, 0.24, 1.0], 0.65, 0.22, [0.10, 0.07, 0.01]),
    "PearlWhite":   ([0.95, 0.97, 1.00, 1.0], 0.04, 0.24, [0, 0, 0]),
    "DarkArmor":    ([0.11, 0.12, 0.16, 1.0], 0.34, 0.36, [0, 0, 0]),
    "EyeWhite":     ([0.99, 0.99, 1.00, 1.0], 0.00, 0.14, [0, 0, 0]),
    "EyeDark":      ([0.06, 0.07, 0.10, 1.0], 0.06, 0.18, [0, 0, 0]),
    "DeepRed":      ([0.82, 0.16, 0.18, 1.0], 0.12, 0.32, [0, 0, 0]),
    "PinkSnout":    ([0.98, 0.68, 0.76, 1.0], 0.04, 0.32, [0, 0, 0]),
    "CarrotOrange": ([0.98, 0.48, 0.10, 1.0], 0.04, 0.36, [0.06, 0.02, 0.0]),
    "WoodBrown":    ([0.42, 0.26, 0.14, 1.0], 0.05, 0.62, [0, 0, 0]),
}


def _sphere(rx, ry, rz, cx=0.0, cy=0.0, cz=0.0, sub=2):
    m = trimesh.creation.icosphere(subdivisions=sub, radius=1.0)
    m.apply_scale([rx, ry, rz])
    m.apply_translation([cx, cy, cz])
    return m


def _box(sx, sy, sz, cx=0.0, cy=0.0, cz=0.0, rx=0.0, ry=0.0, rz=0.0):
    m = trimesh.creation.box(extents=[sx, sy, sz])
    if rx:
        m.apply_transform(rotation_matrix(math.radians(rx), [1, 0, 0]))
    if ry:
        m.apply_transform(rotation_matrix(math.radians(ry), [0, 1, 0]))
    if rz:
        m.apply_transform(rotation_matrix(math.radians(rz), [0, 0, 1]))
    m.apply_translation([cx, cy, cz])
    return m


def _cyl(r, h, cx=0.0, cy=0.0, cz=0.0, sec=20, rx=0.0, ry=0.0, rz=0.0):
    m = trimesh.creation.cylinder(radius=r, height=h, sections=sec)
    # trimesh cylinder defaults to Z-axis -> rotate 90 deg around X so height is along Y-axis
    m.apply_transform(rotation_matrix(math.radians(90), [1, 0, 0]))
    if rx:
        m.apply_transform(rotation_matrix(math.radians(rx), [1, 0, 0]))
    if ry:
        m.apply_transform(rotation_matrix(math.radians(ry), [0, 1, 0]))
    if rz:
        m.apply_transform(rotation_matrix(math.radians(rz), [0, 0, 1]))
    m.apply_translation([cx, cy, cz])
    return m


def _cone(r, h, cx=0.0, cy=0.0, cz=0.0, sec=20, rx=0.0, ry=0.0, rz=0.0):
    m = trimesh.creation.cone(radius=r, height=h, sections=sec)
    m.apply_transform(rotation_matrix(math.radians(-90), [1, 0, 0]))
    if rx:
        m.apply_transform(rotation_matrix(math.radians(rx), [1, 0, 0]))
    if ry:
        m.apply_transform(rotation_matrix(math.radians(ry), [0, 1, 0]))
    if rz:
        m.apply_transform(rotation_matrix(math.radians(rz), [0, 0, 1]))
    m.apply_translation([cx, cy, cz])
    return m


def _capsule(r, h, cx=0.0, cy=0.0, cz=0.0, sec=16, rx=0.0, ry=0.0, rz=0.0):
    m = trimesh.creation.capsule(height=h, radius=r, count=[8, sec])
    m.apply_transform(rotation_matrix(math.radians(90), [1, 0, 0]))
    if rx:
        m.apply_transform(rotation_matrix(math.radians(rx), [1, 0, 0]))
    if ry:
        m.apply_transform(rotation_matrix(math.radians(ry), [0, 1, 0]))
    if rz:
        m.apply_transform(rotation_matrix(math.radians(rz), [0, 0, 1]))
    m.apply_translation([cx, cy, cz])
    return m


def _torus(major_r, minor_r, cx=0.0, cy=0.0, cz=0.0, rx=90.0, ry=0.0, rz=0.0):
    m = trimesh.creation.torus(major_radius=major_r, minor_radius=minor_r, major_sections=22, minor_sections=10)
    if rx:
        m.apply_transform(rotation_matrix(math.radians(rx), [1, 0, 0]))
    if ry:
        m.apply_transform(rotation_matrix(math.radians(ry), [0, 1, 0]))
    if rz:
        m.apply_transform(rotation_matrix(math.radians(rz), [0, 0, 1]))
    m.apply_translation([cx, cy, cz])
    return m


def _pedestal():
    return [
        (_cyl(0.36, 0.06, 0, 0.03, 0, sec=22), "DarkArmor"),
        (_cyl(0.33, 0.05, 0, 0.08, 0, sec=22), "TeamAccent"),
        (_torus(0.33, 0.020, 0, 0.065, 0), "GoldTrim"),
        (_torus(0.30, 0.015, 0, 0.105, 0), "TeamGlow"),
    ]


def _cute_eyes(cy, cz, sep=0.105, scale=1.0):
    parts = []
    for s in (-1, 1):
        parts.append((_sphere(0.056 * scale, 0.064 * scale, 0.035 * scale, s * sep, cy, cz, sub=2), "EyeWhite"))
        parts.append((_sphere(0.034 * scale, 0.040 * scale, 0.025 * scale, s * sep, cy - 0.004 * scale, cz + 0.022 * scale, sub=2), "EyeDark"))
        parts.append((_sphere(0.013 * scale, 0.013 * scale, 0.012 * scale, s * sep + 0.015 * scale, cy + 0.018 * scale, cz + 0.036 * scale, sub=1), "PearlWhite"))
    return parts


def build_buddy_barong():
    """Buddy Barong: chibi Buddy chubby bertopeng Barong Bali lucu, surai berlapis, taring mungil, tanduk emas."""
    p = _pedestal()
    # Kaki mungil gaya Buddy
    for s in (-1, 1):
        p.append((_capsule(0.085, 0.14, s * 0.115, 0.21, 0.01), "TeamAccent"))
        p.append((_sphere(0.095, 0.062, 0.115, s * 0.115, 0.14, 0.035), "GoldTrim"))
    # Badan chubby bundar + sabuk emas
    p.append((_sphere(0.26, 0.25, 0.23, 0, 0.49, 0, sub=3), "TeamPrimary"))
    p.append((_torus(0.245, 0.032, 0, 0.37, 0), "GoldTrim"))
    p.append((_sphere(0.11, 0.09, 0.06, 0, 0.48, 0.21, sub=2), "GoldTrim"))
    p.append((_sphere(0.055, 0.055, 0.04, 0, 0.48, 0.25, sub=2), "TeamGlow"))
    # Tangan mungil terangkat ceria
    for s in (-1, 1):
        p.append((_capsule(0.068, 0.16, s * 0.29, 0.52, 0.04, rz=s * -28, rx=-15), "TeamPrimary"))
        p.append((_sphere(0.072, 0.072, 0.072, s * 0.34, 0.45, 0.08, sub=2), "GoldTrim"))
    # Kepala Buddy + topeng Barong besar membulat
    p.append((_sphere(0.29, 0.26, 0.27, 0, 0.90, 0.01, sub=3), "DeepRed"))
    # Pipi & rahang Barong imut
    for s in (-1, 1):
        p.append((_sphere(0.11, 0.09, 0.08, s * 0.16, 0.80, 0.19, sub=2), "GoldTrim"))
    p.append((_sphere(0.16, 0.075, 0.10, 0, 0.77, 0.21, sub=2), "DarkArmor"))
    # Taring mungil putih kiri-kanan
    for s in (-1, 1):
        p.append((_cone(0.034, 0.095, s * 0.09, 0.76, 0.275, sec=14, rx=165), "PearlWhite"))
    # Hidung Barong bundar emas
    p.append((_sphere(0.065, 0.050, 0.055, 0, 0.86, 0.275, sub=2), "GoldTrim"))
    # Mata besar ekspresif + alis tebal emas
    p.extend(_cute_eyes(0.93, 0.245, sep=0.11, scale=1.18))
    for s in (-1, 1):
        p.append((_capsule(0.024, 0.11, s * 0.115, 1.02, 0.24, rz=90 + s * 18), "GoldTrim"))
    # Surai bulu putih melingkar di sekeliling kepala
    for deg in range(-150, 151, 30):
        rad = math.radians(deg)
        sx = math.sin(rad) * 0.305
        sz = -math.cos(rad) * 0.24 - 0.03
        p.append((_sphere(0.095, 0.115, 0.095, sx, 0.91, sz, sub=2), "PearlWhite"))
    # Mahkota Barong + permata neon di dahi + 2 tanduk melengkung
    p.append((_cone(0.15, 0.24, 0, 1.11, 0.02, sec=18), "GoldTrim"))
    p.append((_sphere(0.055, 0.065, 0.04, 0, 1.07, 0.23, sub=2), "TeamGlow"))
    for s in (-1, 1):
        p.append((_cone(0.052, 0.22, s * 0.21, 1.09, 0.06, sec=14, rz=s * -35), "GoldTrim"))
    return p


def build_buddy_celengan():
    """Buddy Celengan: chibi celengan gemoy berkuping lucu, moncong pink, celah koin + koin emas menyembul."""
    p = _pedestal()
    # 4 kaki gemoy pendek bergaya celengan duduk/berdiri
    for sx in (-1, 1):
        for sz in (-0.09, 0.09):
            p.append((_capsule(0.072, 0.10, sx * 0.145, 0.19, sz), "TeamAccent"))
            p.append((_sphere(0.078, 0.048, 0.088, sx * 0.145, 0.135, sz + 0.015), "DarkArmor"))
    # Tubuh celengan super bulat & gemoy (lebih lebar)
    p.append((_sphere(0.32, 0.30, 0.31, 0, 0.50, 0.0, sub=3), "TeamPrimary"))
    # Syal leher warna aksen + lonceng emas
    p.append((_torus(0.24, 0.042, 0, 0.72, 0.01), "TeamAccent"))
    p.append((_sphere(0.055, 0.055, 0.055, 0, 0.67, 0.26, sub=2), "GoldTrim"))
    # Tangan mungil menempel lucu di sisi perut
    for s in (-1, 1):
        p.append((_sphere(0.085, 0.075, 0.085, s * 0.33, 0.50, 0.08, sub=2), "TeamPrimary"))
    # Ekor keriting mungil di belakang
    p.append((_torus(0.055, 0.022, 0, 0.47, -0.32, rx=10, ry=90), "PinkSnout"))
    # Kepala bulat gemoy
    p.append((_sphere(0.28, 0.25, 0.27, 0, 0.92, 0.02, sub=3), "TeamPrimary"))
    # Moncong celengan pink oval + 2 lubang hidung gelap
    p.append((_sphere(0.115, 0.082, 0.075, 0, 0.87, 0.275, sub=2), "PinkSnout"))
    for s in (-1, 1):
        p.append((_sphere(0.022, 0.032, 0.020, s * 0.042, 0.875, 0.338, sub=1), "DarkArmor"))
    # Mata besar imut + pipi merona
    p.extend(_cute_eyes(0.97, 0.245, sep=0.115, scale=1.10))
    for s in (-1, 1):
        p.append((_sphere(0.048, 0.030, 0.025, s * 0.175, 0.89, 0.225, sub=1), "PinkSnout"))
    # Telinga celengan segitiga bulat kiri-kanan
    for s in (-1, 1):
        p.append((_cone(0.085, 0.16, s * 0.20, 1.07, 0.01, sec=16, rz=s * -28), "TeamAccent"))
        p.append((_cone(0.052, 0.10, s * 0.195, 1.07, 0.045, sec=14, rz=s * -28), "PinkSnout"))
    # Celah koin gelap di puncak kepala + KOIN EMAS besar yang sedang masuk!
    p.append((_box(0.16, 0.026, 0.045, 0, 1.165, 0.01), "DarkArmor"))
    p.append((_cyl(0.115, 0.028, 0, 1.24, 0.01, sec=24, rx=90, rz=14), "GoldTrim"))
    p.append((_torus(0.085, 0.014, 0, 1.24, 0.01, rx=0, rz=14), "TeamGlow"))
    return p


def build_buddy_salju():
    """Buddy Salju: chibi manusia salju 2 bola PearlWhite, syal tim, hidung wortel, tangan ranting, topi sulap."""
    p = _pedestal()
    # Bola salju bawah (perut gemuk)
    p.append((_sphere(0.31, 0.28, 0.30, 0, 0.39, 0.0, sub=3), "PearlWhite"))
    # 2 kancing warna tim + kancing tengah berkilau di perut
    p.append((_sphere(0.040, 0.040, 0.028, 0, 0.47, 0.29, sub=2), "TeamPrimary"))
    p.append((_sphere(0.040, 0.040, 0.028, 0, 0.34, 0.295, sub=2), "TeamGlow"))
    # Tangan ranting kayu kiri-kanan terangkat ceria
    for s in (-1, 1):
        p.append((_capsule(0.024, 0.22, s * 0.34, 0.50, 0.02, rz=s * -58), "WoodBrown"))
        p.append((_capsule(0.016, 0.08, s * 0.43, 0.57, 0.02, rz=s * -20), "WoodBrown"))
        p.append((_capsule(0.015, 0.07, s * 0.44, 0.51, 0.04, rz=s * -95), "WoodBrown"))
    # Syal leher warna TeamPrimary + ujung syal menjuntai di depan kanan
    p.append((_torus(0.22, 0.055, 0, 0.65, 0.0), "TeamPrimary"))
    p.append((_box(0.09, 0.22, 0.045, 0.13, 0.52, 0.24, rx=-14, rz=10), "TeamAccent"))
    p.append((_box(0.092, 0.04, 0.048, 0.145, 0.41, 0.265, rx=-14, rz=10), "GoldTrim"))
    # Bola salju kepala
    p.append((_sphere(0.255, 0.24, 0.25, 0, 0.88, 0.0, sub=3), "PearlWhite"))
    # Mata besar imut + senyum titik-titik
    p.extend(_cute_eyes(0.93, 0.22, sep=0.095, scale=1.05))
    for i, ang in enumerate((-28, -14, 0, 14, 28)):
        rad = math.radians(ang)
        p.append((_sphere(0.016, 0.016, 0.016, math.sin(rad) * 0.14, 0.805 + abs(ang) * 0.0007, 0.235 - abs(ang) * 0.0005, sub=1), "EyeDark"))
    # Hidung wortel oranye runcing ke depan (+Z)
    p.append((_cone(0.042, 0.19, 0, 0.875, 0.23, sec=16, rx=90), "CarrotOrange"))
    # Topi sulap (top hat) sedikit miring sporty + pita warna tim & emas
    p.append((_cyl(0.27, 0.036, -0.02, 1.09, 0.0, sec=24, rz=8), "DarkArmor"))
    p.append((_cyl(0.175, 0.23, -0.04, 1.21, 0.0, sec=22, rz=8), "DarkArmor"))
    p.append((_cyl(0.183, 0.055, -0.03, 1.135, 0.0, sec=22, rz=8), "TeamPrimary"))
    p.append((_torus(0.184, 0.014, -0.03, 1.162, 0.0, rx=90, rz=8), "GoldTrim"))
    return p


def normalize_parts(parts, target_h=1.35, max_fp=1.00):
    all_v = np.vstack([m.vertices for m, _ in parts])
    mins, maxs = all_v.min(axis=0), all_v.max(axis=0)
    cx = (mins[0] + maxs[0]) * 0.5
    cz = (mins[2] + maxs[2]) * 0.5
    y0 = mins[1]
    h = maxs[1] - mins[1]
    fp = max(maxs[0] - mins[0], maxs[2] - mins[2])
    s = min(target_h / h, max_fp / fp) if h > 0 and fp > 0 else 1.0
    out = []
    for m, mat in parts:
        m2 = m.copy()
        m2.apply_translation([-cx, -y0, -cz])
        m2.apply_scale(s)
        out.append((m2, mat))
    return out


def align4(n: int) -> int:
    return (n + 3) & ~3


def build_glb(parts) -> bytes:
    grouped: dict[str, list[trimesh.Trimesh]] = {}
    for m, mat in parts:
        grouped.setdefault(mat, []).append(m)

    bin_chunks = []
    buffer_views = []
    accessors = []
    primitives = []
    mat_order = list(grouped.keys())

    def add_buf(raw: bytes, target: int) -> int:
        offset = sum(len(c) for c in bin_chunks)
        pad = align4(offset) - offset
        if pad:
            bin_chunks.append(b"\x00" * pad)
            offset += pad
        bin_chunks.append(raw)
        bv_idx = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(raw), "target": target})
        return bv_idx

    for mat_idx, mname in enumerate(mat_order):
        mesh = trimesh.util.concatenate(grouped[mname])
        verts = np.asarray(mesh.vertices, dtype=np.float32)
        norms = np.asarray(mesh.vertex_normals, dtype=np.float32)
        faces = np.asarray(mesh.faces, dtype=np.uint32).reshape(-1)

        bv_pos = add_buf(verts.tobytes(), 34962)
        bv_nrm = add_buf(norms.tobytes(), 34962)
        bv_idx = add_buf(faces.tobytes(), 34963)

        acc_pos = len(accessors)
        accessors.append({
            "bufferView": bv_pos, "componentType": 5126, "count": len(verts), "type": "VEC3",
            "min": verts.min(axis=0).tolist(), "max": verts.max(axis=0).tolist(),
        })
        acc_nrm = len(accessors)
        accessors.append({"bufferView": bv_nrm, "componentType": 5126, "count": len(norms), "type": "VEC3"})
        acc_idx = len(accessors)
        accessors.append({"bufferView": bv_idx, "componentType": 5125, "count": len(faces), "type": "SCALAR"})

        primitives.append({
            "attributes": {"POSITION": acc_pos, "NORMAL": acc_nrm},
            "indices": acc_idx,
            "material": mat_idx,
        })

    materials = []
    for mname in mat_order:
        color, metal, rough, emis = MATS[mname]
        mat = {
            "name": mname,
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
    blob += b"\x00" * (align4(len(blob)) - len(blob))

    gltf = {
        "asset": {"version": "2.0", "generator": "3d-ludo-buddy-variants"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"name": "PawnRoot", "mesh": 0}],
        "meshes": [{"primitives": primitives}],
        "materials": materials,
        "accessors": accessors,
        "bufferViews": buffer_views,
        "buffers": [{"byteLength": len(blob)}],
    }

    jbytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    jbytes += b" " * (align4(len(jbytes)) - len(jbytes))
    total_len = 12 + 8 + len(jbytes) + 8 + len(blob)

    out = bytearray()
    out += b"glTF"
    out += struct.pack("<II", 2, total_len)
    out += struct.pack("<I", len(jbytes)) + b"JSON" + jbytes
    out += struct.pack("<I", len(blob)) + b"BIN\x00" + blob
    return bytes(out)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    builders = [
        ("buddy_barong", build_buddy_barong),
        ("buddy_celengan", build_buddy_celengan),
        ("buddy_salju", build_buddy_salju),
    ]
    for pid, fn in builders:
        parts = normalize_parts(fn(), target_h=1.35, max_fp=1.00)
        data = build_glb(parts)
        out_path = OUT / f"{pid}.glb"
        out_path.write_bytes(data)
        all_v = np.vstack([m.vertices for m, _ in parts])
        tris = sum(len(m.faces) for m, _ in parts)
        mins, maxs = all_v.min(axis=0), all_v.max(axis=0)
        print(f"OK {out_path.name:<22} {len(data)/1024:6.1f} KB | tris={tris:5d} | W={maxs[0]-mins[0]:.2f} H={maxs[1]-mins[1]:.2f} D={maxs[2]-mins[2]:.2f} | Ymin={mins[1]:.3f}")


if __name__ == "__main__":
    main()
