#!/usr/bin/env python3
"""Generate 4 high-detail, aesthetic Chibi 3D pawn .glb files (3k-5k tris, Ymin=0.0, H=1.35)."""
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
    "TeamPrimary":  ([0.22, 0.58, 0.94, 1.0], 0.08, 0.30, [0, 0, 0]),
    "TeamAccent":   ([0.14, 0.34, 0.72, 1.0], 0.10, 0.34, [0, 0, 0]),
    "TeamGlow":     ([0.45, 0.92, 1.00, 1.0], 0.04, 0.18, [0.22, 0.78, 1.00]),
    "GoldTrim":     ([0.96, 0.78, 0.24, 1.0], 0.62, 0.24, [0.10, 0.07, 0.01]),
    "SkinFace":     ([0.96, 0.82, 0.68, 1.0], 0.02, 0.48, [0, 0, 0]),
    "EyeWhite":     ([0.98, 0.99, 1.00, 1.0], 0.00, 0.16, [0, 0, 0]),
    "EyeDark":      ([0.07, 0.08, 0.11, 1.0], 0.06, 0.22, [0, 0, 0]),
    "PearlWhite":   ([0.94, 0.96, 0.99, 1.0], 0.08, 0.22, [0, 0, 0]),
    "DarkArmor":    ([0.11, 0.12, 0.16, 1.0], 0.38, 0.36, [0, 0, 0]),
    "NeonCyan":     ([0.18, 0.94, 1.00, 1.0], 0.06, 0.18, [0.12, 0.72, 0.92]),
    "NeonMagenta":  ([0.98, 0.24, 0.72, 1.0], 0.06, 0.20, [0.62, 0.10, 0.42]),
    "DeepRed":      ([0.76, 0.14, 0.16, 1.0], 0.16, 0.36, [0, 0, 0]),
}


def _sphere(rx, ry, rz, cx=0, cy=0, cz=0, sub=2):
    m = trimesh.creation.icosphere(subdivisions=sub, radius=1.0)
    m.apply_scale([rx, ry, rz])
    m.apply_translation([cx, cy, cz])
    return m


def _cyl(r, h, cx=0, cy=0, cz=0, sec=18, rx=0.0, ry=0.0, rz=0.0):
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


def _cone(r, h, cx=0, cy=0, cz=0, sec=20, rx=0.0, ry=0.0, rz=0.0):
    m = trimesh.creation.cone(radius=r, height=h, sections=sec)
    # trimesh cone base sits at z=0, apex at z=h -> rotate -90 around X so base at y=0, apex at y=h
    m.apply_transform(rotation_matrix(math.radians(-90), [1, 0, 0]))
    if rx:
        m.apply_transform(rotation_matrix(math.radians(rx), [1, 0, 0]))
    if ry:
        m.apply_transform(rotation_matrix(math.radians(ry), [0, 1, 0]))
    if rz:
        m.apply_transform(rotation_matrix(math.radians(rz), [0, 0, 1]))
    m.apply_translation([cx, cy, cz])
    return m


def _capsule(r, h, cx=0, cy=0, cz=0, sec=18, rx=0.0, ry=0.0, rz=0.0):
    m = trimesh.creation.capsule(height=h, radius=r, count=[10, sec])
    # capsule axis is Z -> rotate 90 around X so axis is Y
    m.apply_transform(rotation_matrix(math.radians(90), [1, 0, 0]))
    if rx:
        m.apply_transform(rotation_matrix(math.radians(rx), [1, 0, 0]))
    if ry:
        m.apply_transform(rotation_matrix(math.radians(ry), [0, 1, 0]))
    if rz:
        m.apply_transform(rotation_matrix(math.radians(rz), [0, 0, 1]))
    m.apply_translation([cx, cy, cz])
    return m


def _torus(major_r, minor_r, cx=0, cy=0, cz=0, rx=90.0, ry=0.0, rz=0.0):
    m = trimesh.creation.torus(major_radius=major_r, minor_radius=minor_r, major_sections=20, minor_sections=10)
    if rx:
        m.apply_transform(rotation_matrix(math.radians(rx), [1, 0, 0]))
    if ry:
        m.apply_transform(rotation_matrix(math.radians(ry), [0, 1, 0]))
    if rz:
        m.apply_transform(rotation_matrix(math.radians(rz), [0, 0, 1]))
    m.apply_translation([cx, cy, cz])
    return m


def _pedestal():
    """Tiered beveled circular pedestal sitting cleanly at Y=0.00."""
    return [
        (_cyl(0.36, 0.06, 0, 0.03, 0, sec=20), "DarkArmor"),
        (_cyl(0.33, 0.05, 0, 0.08, 0, sec=20), "TeamAccent"),
        (_torus(0.33, 0.022, 0, 0.065, 0), "GoldTrim"),
        (_torus(0.30, 0.015, 0, 0.105, 0), "TeamGlow"),
    ]


def _chibi_core(body_mat="TeamPrimary", face_mat="SkinFace", arm_spread=0.27):
    """Smooth sculpted Chibi legs, rounded torso, arms, shoulders, head & expressive eyes."""
    p = _pedestal()
    # Boots & legs
    for s in (-1, 1):
        p.append((_capsule(0.085, 0.18, s * 0.11, 0.22, 0.01, sec=16), "DarkArmor"))
        p.append((_sphere(0.095, 0.065, 0.115, s * 0.11, 0.145, 0.03, sub=2), "TeamAccent"))
    # Rounded armored torso
    p.append((_sphere(0.24, 0.25, 0.20, 0, 0.52, 0, sub=2), body_mat))
    p.append((_torus(0.22, 0.030, 0, 0.37, 0), "GoldTrim"))
    # Arms & hands
    for s in (-1, 1):
        p.append((_capsule(0.068, 0.20, s * arm_spread, 0.50, 0.02, sec=14, rz=s * 18), body_mat))
        p.append((_sphere(0.072, 0.072, 0.072, s * (arm_spread + 0.04), 0.39, 0.04, sub=2), "PearlWhite"))
        p.append((_sphere(0.095, 0.085, 0.095, s * (arm_spread - 0.02), 0.64, 0.0, sub=2), "TeamAccent"))
    # Cute Chibi head
    p.append((_sphere(0.26, 0.24, 0.24, 0, 0.94, 0.01, sub=2), face_mat))
    # Expressive eyes with highlight
    for s in (-1, 1):
        p.append((_sphere(0.054, 0.062, 0.030, s * 0.095, 0.94, 0.225, sub=2), "EyeWhite"))
        p.append((_sphere(0.034, 0.042, 0.025, s * 0.095, 0.938, 0.242, sub=2), "EyeDark"))
        p.append((_sphere(0.013, 0.013, 0.012, s * 0.082, 0.956, 0.258, sub=1), "PearlWhite"))
    return p


def build_garuda_emas():
    p = _chibi_core("TeamPrimary", "SkinFace")
    # Chest shield & glowing core
    p.append((_sphere(0.14, 0.14, 0.06, 0, 0.56, 0.18, sub=2), "GoldTrim"))
    p.append((_sphere(0.075, 0.085, 0.045, 0, 0.56, 0.225, sub=2), "TeamGlow"))
    # Garuda golden helmet dome + crest + beak visor
    p.append((_sphere(0.285, 0.23, 0.275, 0, 1.01, -0.01, sub=2), "GoldTrim"))
    p.append((_cone(0.075, 0.22, 0, 1.15, 0.02, sec=16, rx=-12), "GoldTrim"))
    p.append((_cone(0.050, 0.16, 0, 1.14, -0.08, sec=14, rx=-28), "TeamGlow"))
    # Golden beak brow
    p.append((_cone(0.065, 0.14, 0, 1.03, 0.22, sec=14, rx=105), "GoldTrim"))
    # Sweeping layered Garuda wings (compact width <= 0.98)
    for s in (-1, 1):
        p.append((_sphere(0.11, 0.095, 0.11, s * 0.27, 0.66, 0.0, sub=2), "GoldTrim"))
        for idx, (ang, yoff, length) in enumerate([(22, 0.72, 0.34), (8, 0.62, 0.30), (-10, 0.52, 0.24)]):
            wing_m = _sphere(length * 0.55, 0.055, 0.032, 0, 0, 0, sub=2)
            wing_m.apply_transform(rotation_matrix(math.radians(s * ang), [0, 0, 1]))
            wing_m.apply_transform(rotation_matrix(math.radians(-s * 28), [0, 1, 0]))
            wing_m.apply_translation([s * (0.29 + idx * 0.02), yoff, -0.17 - idx * 0.01])
            p.append((wing_m, "GoldTrim" if idx != 1 else "TeamGlow"))
    return p


def build_gatotkaca_cyber():
    p = _chibi_core("DarkArmor", "SkinFace")
    # Iconic glowing chest star (8-point via 2 crossed diamonds)
    p.append((_sphere(0.12, 0.12, 0.04, 0, 0.56, 0.19, sub=2), "GoldTrim"))
    for ang in (0, 45):
        st = _sphere(0.085, 0.085, 0.035, 0, 0, 0, sub=1)
        st.apply_transform(rotation_matrix(math.radians(ang), [0, 0, 1]))
        st.apply_translation([0, 0.56, 0.22])
        p.append((st, "TeamGlow"))
    # Cyber armored shoulder pauldrons
    for s in (-1, 1):
        p.append((_sphere(0.12, 0.10, 0.12, s * 0.28, 0.66, 0.0, sub=2), "TeamPrimary"))
        p.append((_torus(0.095, 0.016, s * 0.28, 0.66, 0.0, rx=90, rz=s * 25), "GoldTrim"))
    # Gatotkaca cyber helmet + winged ear fins + crown spire
    p.append((_sphere(0.28, 0.22, 0.27, 0, 1.02, -0.01, sub=2), "TeamPrimary"))
    p.append((_torus(0.26, 0.024, 0, 1.06, 0.0), "GoldTrim"))
    p.append((_cone(0.08, 0.22, 0, 1.16, -0.02, sec=16), "GoldTrim"))
    for s in (-1, 1):
        fin = _cone(0.055, 0.20, 0, 0, 0, sec=12)
        fin.apply_transform(rotation_matrix(math.radians(s * -58), [0, 0, 1]))
        fin.apply_translation([s * 0.25, 1.04, -0.02])
        p.append((fin, "GoldTrim"))
    # Flowing cyber cape on back
    p.append((_sphere(0.24, 0.28, 0.055, 0, 0.46, -0.20, sub=2), "TeamAccent"))
    # Energy blade in right hand
    p.append((_cyl(0.024, 0.14, 0.34, 0.42, 0.10, sec=12, rx=25), "GoldTrim"))
    p.append((_capsule(0.026, 0.36, 0.35, 0.64, 0.18, sec=12, rx=25), "NeonCyan"))
    return p


def build_barong_neon():
    p = _chibi_core("TeamPrimary", "DeepRed")
    # Ceremonial gold collar & vest
    p.append((_torus(0.23, 0.045, 0, 0.70, 0.0), "GoldTrim"))
    p.append((_sphere(0.11, 0.12, 0.05, 0, 0.54, 0.19, sub=2), "GoldTrim"))
    p.append((_sphere(0.06, 0.06, 0.035, 0, 0.54, 0.225, sub=2), "TeamGlow"))
    # Ornate mane ruff around head (8 sculpted spheres)
    for k in range(10):
        ang = math.radians(k * 36.0)
        mx = math.cos(ang) * 0.29
        my = 0.94 + math.sin(ang) * 0.26
        p.append((_sphere(0.095, 0.095, 0.085, mx, my, -0.06, sub=2), "PearlWhite" if k % 2 == 0 else "TeamAccent"))
    # Barong golden crown + glowing forehead jewel + curved horns
    p.append((_cyl(0.19, 0.12, 0, 1.18, 0.0, sec=18), "GoldTrim"))
    p.append((_cone(0.09, 0.18, 0, 1.22, 0.0, sec=16), "GoldTrim"))
    p.append((_sphere(0.052, 0.052, 0.035, 0, 1.07, 0.225, sub=2), "TeamGlow"))
    for s in (-1, 1):
        horn = _cone(0.048, 0.18, 0, 0, 0, sec=14)
        horn.apply_transform(rotation_matrix(math.radians(s * -38), [0, 0, 1]))
        horn.apply_translation([s * 0.16, 1.18, 0.02])
        p.append((horn, "GoldTrim"))
        # Cute golden tusks
        tusk = _cone(0.026, 0.08, 0, 0, 0, sec=10)
        tusk.apply_transform(rotation_matrix(math.radians(s * -18), [0, 0, 1]))
        tusk.apply_translation([s * 0.08, 0.80, 0.22])
        p.append((tusk, "PearlWhite"))
    return p


def build_ratu_mahkota():
    p = _pedestal()
    # Elegant flared royal gown
    p.append((_cone(0.32, 0.62, 0, 0.10, 0, sec=20), "TeamPrimary"))
    p.append((_torus(0.30, 0.028, 0, 0.14, 0), "GoldTrim"))
    p.append((_torus(0.20, 0.026, 0, 0.44, 0), "GoldTrim"))
    p.append((_sphere(0.20, 0.20, 0.18, 0, 0.56, 0, sub=2), "TeamPrimary"))
    p.append((_sphere(0.08, 0.08, 0.04, 0, 0.60, 0.17, sub=2), "TeamGlow"))
    # Arms & royal puffy sleeves
    for s in (-1, 1):
        p.append((_sphere(0.095, 0.095, 0.095, s * 0.23, 0.64, 0.0, sub=2), "PearlWhite"))
        p.append((_capsule(0.056, 0.18, s * 0.26, 0.50, 0.03, sec=14, rz=s * 16), "TeamAccent"))
        p.append((_sphere(0.060, 0.060, 0.060, s * 0.30, 0.40, 0.05, sub=2), "SkinFace"))
    # Head, hair & bun
    p.append((_sphere(0.25, 0.235, 0.235, 0, 0.94, 0.01, sub=2), "SkinFace"))
    p.append((_sphere(0.265, 0.22, 0.255, 0, 0.99, -0.04, sub=2), "DarkArmor"))
    p.append((_sphere(0.11, 0.11, 0.11, 0, 1.06, -0.22, sub=2), "DarkArmor"))
    # Expressive eyes
    for s in (-1, 1):
        p.append((_sphere(0.052, 0.060, 0.028, s * 0.092, 0.94, 0.22, sub=2), "EyeWhite"))
        p.append((_sphere(0.032, 0.040, 0.024, s * 0.092, 0.938, 0.236, sub=2), "EyeDark"))
        p.append((_sphere(0.013, 0.013, 0.012, s * 0.080, 0.955, 0.252, sub=1), "PearlWhite"))
    # Ornate 3-spire royal crown + glowing gem
    p.append((_cyl(0.17, 0.09, 0, 1.18, 0.0, sec=18), "GoldTrim"))
    for ox, h in [(-0.11, 0.14), (0.0, 0.20), (0.11, 0.14)]:
        p.append((_cone(0.042, h, ox, 1.21, 0.02, sec=14), "GoldTrim"))
    p.append((_sphere(0.046, 0.046, 0.046, 0, 1.40, 0.02, sub=2), "TeamGlow"))
    # Crystal scepter in right hand
    p.append((_cyl(0.020, 0.82, 0.34, 0.56, 0.08, sec=12), "GoldTrim"))
    p.append((_torus(0.070, 0.016, 0.34, 1.02, 0.08, rx=0), "GoldTrim"))
    p.append((_sphere(0.055, 0.065, 0.055, 0.34, 1.02, 0.08, sub=2), "TeamGlow"))
    return p


def normalize_parts(parts, target_h=1.35, max_fp=1.00):
    """Ground Ymin=0.000 and normalize uniform height to target_h (capped by max_fp)."""
    all_v = np.vstack([m.vertices for m, _ in parts])
    mins = all_v.min(axis=0)
    maxs = all_v.max(axis=0)
    cx = (mins[0] + maxs[0]) * 0.5
    cz = (mins[2] + maxs[2]) * 0.5
    ymin = mins[1]
    w, h, d = maxs[0] - mins[0], maxs[1] - mins[1], maxs[2] - mins[2]
    sc = target_h / max(h, 0.1)
    if w * sc > max_fp:
        sc = min(sc, max_fp / w)
    if d * sc > max_fp:
        sc = min(sc, max_fp / d)
    out = []
    for m, mname in parts:
        mc = m.copy()
        mc.apply_translation([-cx, -ymin, -cz])
        mc.apply_scale(sc)
        out.append((mc, mname))
    return out


def align4(n: int) -> int:
    return (n + 3) & ~3


def build_glb(parts) -> bytes:
    grouped: dict[str, list[trimesh.Trimesh]] = {}
    for m, mname in parts:
        grouped.setdefault(mname, []).append(m)

    bin_chunks = []
    buffer_views = []
    accessors = []
    primitives = []
    mat_order = list(grouped.keys())
    offset = 0

    for m_idx, mname in enumerate(mat_order):
        merged = trimesh.util.concatenate(grouped[mname])
        v = np.asarray(merged.vertices, dtype=np.float32)
        n = np.asarray(merged.vertex_normals, dtype=np.float32)
        idx = np.asarray(merged.faces.reshape(-1), dtype=np.uint32)

        vbytes = v.tobytes()
        pad = align4(len(vbytes)) - len(vbytes)
        bv_v = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(vbytes), "target": 34962})
        bin_chunks.append(vbytes + b"\x00" * pad)
        acc_v = len(accessors)
        accessors.append({
            "bufferView": bv_v, "componentType": 5126, "count": len(v),
            "type": "VEC3",
            "min": [float(x) for x in v.min(axis=0)],
            "max": [float(x) for x in v.max(axis=0)],
        })
        offset += len(vbytes) + pad

        nbytes = n.tobytes()
        pad = align4(len(nbytes)) - len(nbytes)
        bv_n = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(nbytes), "target": 34962})
        bin_chunks.append(nbytes + b"\x00" * pad)
        acc_n = len(accessors)
        accessors.append({
            "bufferView": bv_n, "componentType": 5126, "count": len(n),
            "type": "VEC3",
        })
        offset += len(nbytes) + pad

        ibytes = idx.tobytes()
        pad = align4(len(ibytes)) - len(ibytes)
        bv_i = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(ibytes), "target": 34963})
        bin_chunks.append(ibytes + b"\x00" * pad)
        acc_i = len(accessors)
        accessors.append({
            "bufferView": bv_i, "componentType": 5125, "count": len(idx),
            "type": "SCALAR",
        })
        offset += len(ibytes) + pad

        primitives.append({
            "attributes": {"POSITION": acc_v, "NORMAL": acc_n},
            "indices": acc_i,
            "material": m_idx,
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
        "asset": {"version": "2.0", "generator": "3d-ludo-aesthetic-pawns"},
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
        ("garuda_emas", build_garuda_emas),
        ("gatotkaca_cyber", build_gatotkaca_cyber),
        ("barong_neon", build_barong_neon),
        ("ratu_mahkota", build_ratu_mahkota),
    ]
    for pid, fn in builders:
        parts = normalize_parts(fn(), target_h=1.35, max_fp=1.00)
        data = build_glb(parts)
        out_path = OUT / f"{pid}.glb"
        out_path.write_bytes(data)
        # Verify bbox & tris
        all_v = np.vstack([m.vertices for m, _ in parts])
        tris = sum(len(m.faces) for m, _ in parts)
        mins, maxs = all_v.min(axis=0), all_v.max(axis=0)
        print(f"OK {out_path.name:<22} {len(data)/1024:6.1f} KB | tris={tris:5d} | W={maxs[0]-mins[0]:.2f} H={maxs[1]-mins[1]:.2f} D={maxs[2]-mins[2]:.2f} | Ymin={mins[1]:.3f}")


if __name__ == "__main__":
    main()
