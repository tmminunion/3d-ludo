#!/usr/bin/env python3
"""Generate low-poly stylized pawn .glb files with TeamPrimary/TeamAccent/TeamGlow slots."""
from __future__ import annotations

import json
import struct
from pathlib import Path

import numpy as np
import trimesh
from trimesh.transformations import rotation_matrix, translation_matrix

OUT = Path(__file__).resolve().parents[1] / "assets" / "pawns"

# Material palette (name -> baseColorFactor rgba + metallic + roughness + emissive)
MATS = {
    "TeamPrimary":  ([0.25, 0.62, 0.95, 1.0], 0.05, 0.28, [0, 0, 0]),
    "TeamAccent":   ([0.15, 0.35, 0.72, 1.0], 0.08, 0.32, [0, 0, 0]),
    "TeamGlow":     ([0.55, 0.95, 1.0, 1.0], 0.02, 0.18, [0.25, 0.75, 1.0]),
    "GoldTrim":     ([0.95, 0.78, 0.28, 1.0], 0.55, 0.28, [0.15, 0.10, 0.02]),
    "SkinFace":     ([0.96, 0.82, 0.68, 1.0], 0.02, 0.45, [0, 0, 0]),
    "EyeWhite":     ([0.97, 0.98, 1.0, 1.0], 0.0, 0.16, [0, 0, 0]),
    "EyeDark":      ([0.08, 0.08, 0.10, 1.0], 0.04, 0.25, [0, 0, 0]),
    "PearlWhite":   ([0.94, 0.96, 0.98, 1.0], 0.04, 0.22, [0, 0, 0]),
    "DarkArmor":    ([0.10, 0.10, 0.12, 1.0], 0.35, 0.40, [0, 0, 0]),
    "RoseMask":     ([0.86, 0.28, 0.48, 1.0], 0.04, 0.32, [0, 0, 0]),
    "NeonCyan":     ([0.20, 0.95, 1.0, 1.0], 0.05, 0.20, [0.10, 0.70, 0.90]),
    "NeonMagenta":  ([1.0, 0.25, 0.75, 1.0], 0.05, 0.20, [0.70, 0.10, 0.45]),
    "NeonGreen":    ([0.30, 1.0, 0.40, 1.0], 0.05, 0.22, [0.10, 0.70, 0.15]),
    "NeonPurple":   ([0.65, 0.30, 1.0, 1.0], 0.05, 0.22, [0.35, 0.10, 0.70]),
    "IceBlue":      ([0.70, 0.90, 1.0, 1.0], 0.15, 0.18, [0.20, 0.40, 0.70]),
    "LavaOrange":   ([1.0, 0.40, 0.10, 1.0], 0.10, 0.30, [0.80, 0.25, 0.05]),
    "DeepRed":      ([0.70, 0.12, 0.12, 1.0], 0.20, 0.35, [0, 0, 0]),
    "SeaTeal":      ([0.10, 0.55, 0.55, 1.0], 0.15, 0.35, [0, 0, 0]),
}


def _box(sx, sy, sz, cx=0, cy=0, cz=0):
    m = trimesh.creation.box(extents=(sx, sy, sz))
    m.apply_translation([cx, cy, cz])
    return m


def _cyl(r, h, cx=0, cy=0, cz=0, sections=12):
    m = trimesh.creation.cylinder(radius=r, height=h, sections=sections)
    m.apply_translation([cx, cy, cz])
    return m


def _sphere(r, cx=0, cy=0, cz=0, subdivisions=1):
    m = trimesh.creation.icosphere(subdivisions=subdivisions, radius=r)
    m.apply_translation([cx, cy, cz])
    return m


def _cone(r, h, cx=0, cy=0, cz=0, sections=12):
    m = trimesh.creation.cone(radius=r, height=h, sections=sections)
    m.apply_translation([cx, cy, cz])
    return m


def base_character(body_mat="TeamPrimary", head_mat="SkinFace", accent="TeamAccent"):
    """Standard humanoid pawn pieces. Returns list of (mesh, mat_name)."""
    parts = []
    # feet / base ring
    parts.append((_cyl(0.32, 0.08, 0, 0.04, 0, 14), "TeamAccent"))
    # legs
    parts.append((_cyl(0.10, 0.28, -0.10, 0.22, 0.02, 10), body_mat))
    parts.append((_cyl(0.10, 0.28, 0.10, 0.22, 0.02, 10), body_mat))
    # torso
    parts.append((_box(0.42, 0.50, 0.28, 0, 0.60, 0), body_mat))
    # chest accent stripe
    parts.append((_box(0.44, 0.10, 0.30, 0, 0.72, 0), accent))
    # arms
    parts.append((_cyl(0.07, 0.36, -0.28, 0.58, 0, 8), body_mat))
    parts.append((_cyl(0.07, 0.36, 0.28, 0.58, 0, 8), body_mat))
    # neck
    parts.append((_cyl(0.08, 0.10, 0, 0.90, 0, 8), head_mat))
    # head
    parts.append((_sphere(0.22, 0, 1.12, 0, 1), head_mat))
    # eyes
    parts.append((_sphere(0.05, -0.07, 1.15, 0.18, 0), "EyeWhite"))
    parts.append((_sphere(0.05, 0.07, 1.15, 0.18, 0), "EyeWhite"))
    parts.append((_sphere(0.028, -0.07, 1.15, 0.22, 0), "EyeDark"))
    parts.append((_sphere(0.028, 0.07, 1.15, 0.22, 0), "EyeDark"))
    return parts


def add_hat(parts, kind="cap", mat="TeamAccent"):
    if kind == "cap":
        parts.append((_cyl(0.24, 0.10, 0, 1.32, 0, 12), mat))
        parts.append((_box(0.30, 0.04, 0.18, 0, 1.28, 0.16), mat))
    elif kind == "crown":
        parts.append((_cyl(0.22, 0.12, 0, 1.34, 0, 12), "GoldTrim"))
        for a in (-0.12, 0, 0.12):
            parts.append((_cone(0.05, 0.12, a, 1.46, 0, 6), "GoldTrim"))
    elif kind == "helmet":
        parts.append((_sphere(0.24, 0, 1.18, 0, 1), "DarkArmor"))
        parts.append((_box(0.50, 0.06, 0.10, 0, 1.20, 0), "GoldTrim"))
    elif kind == "hood":
        parts.append((_sphere(0.26, 0, 1.18, -0.02, 1), mat))
        parts.append((_cone(0.18, 0.28, 0, 1.42, -0.05, 8), mat))
    elif kind == "bandana":
        parts.append((_cyl(0.23, 0.06, 0, 1.28, 0, 12), mat))
    elif kind == "horns":
        parts.append((_cone(0.06, 0.18, -0.14, 1.38, 0, 6), "DarkArmor"))
        parts.append((_cone(0.06, 0.18, 0.14, 1.38, 0, 6), "DarkArmor"))
    elif kind == "spike":
        parts.append((_cone(0.10, 0.22, 0, 1.42, 0, 8), mat))
    return parts


def build_character(spec: dict):
    body = spec.get("body", "TeamPrimary")
    head = spec.get("head", "SkinFace")
    accent = spec.get("accent", "TeamAccent")
    parts = base_character(body, head, accent)
    if "hat" in spec:
        add_hat(parts, spec["hat"], spec.get("hat_mat", accent))
    # extra parts
    for extra in spec.get("extras", []):
        kind = extra[0]
        if kind == "cape":
            parts.append((_box(0.50, 0.55, 0.06, 0, 0.55, -0.18), extra[1]))
        elif kind == "shoulder":
            parts.append((_sphere(0.10, -0.30, 0.82, 0, 0), extra[1]))
            parts.append((_sphere(0.10, 0.30, 0.82, 0, 0), extra[1]))
        elif kind == "belt":
            parts.append((_cyl(0.23, 0.06, 0, 0.40, 0, 12), extra[1]))
        elif kind == "staff":
            parts.append((_cyl(0.03, 1.0, 0.38, 0.70, 0, 6), extra[1]))
            parts.append((_sphere(0.08, 0.38, 1.22, 0, 0), extra[2] if len(extra) > 2 else "TeamGlow"))
        elif kind == "sword":
            parts.append((_box(0.04, 0.55, 0.08, 0.40, 0.70, 0), "PearlWhite"))
            parts.append((_box(0.12, 0.04, 0.10, 0.40, 0.42, 0), "GoldTrim"))
        elif kind == "shield":
            parts.append((_box(0.06, 0.32, 0.26, -0.38, 0.60, 0.05), extra[1]))
        elif kind == "glow_orb":
            parts.append((_sphere(0.10, 0, 1.50, 0, 0), extra[1]))
        elif kind == "mask":
            parts.append((_box(0.28, 0.14, 0.10, 0, 1.12, 0.16), extra[1]))
        elif kind == "wings":
            parts.append((_box(0.55, 0.35, 0.04, -0.35, 0.75, -0.12), extra[1]))
            parts.append((_box(0.55, 0.35, 0.04, 0.35, 0.75, -0.12), extra[1]))
        elif kind == "trident":
            parts.append((_cyl(0.03, 1.05, 0.40, 0.75, 0, 6), "GoldTrim"))
            parts.append((_box(0.18, 0.04, 0.04, 0.40, 1.28, 0), "GoldTrim"))
            for dx in (-0.08, 0, 0.08):
                parts.append((_cone(0.025, 0.12, 0.40 + dx, 1.36, 0, 5), "GoldTrim"))
        elif kind == "tail":
            parts.append((_cyl(0.05, 0.40, 0, 0.35, -0.28, 6), extra[1]))
        elif kind == "visor":
            parts.append((_box(0.30, 0.08, 0.08, 0, 1.16, 0.18), extra[1]))
        elif kind == "antenna":
            parts.append((_cyl(0.015, 0.20, -0.08, 1.40, 0, 5), "PearlWhite"))
            parts.append((_sphere(0.04, -0.08, 1.52, 0, 0), extra[1]))
            parts.append((_cyl(0.015, 0.20, 0.08, 1.40, 0, 5), "PearlWhite"))
            parts.append((_sphere(0.04, 0.08, 1.52, 0, 0), extra[1]))
        elif kind == "badge":
            parts.append((_cyl(0.07, 0.03, 0, 0.72, 0.15, 8), extra[1]))
        elif kind == "aura_ring":
            # thin torus approx with thin cylinder ring pieces
            parts.append((_cyl(0.45, 0.03, 0, 0.15, 0, 16), extra[1]))
    return parts


SPECS = {
    "juara_cyber": {
        "id": "juara_cyber", "name": "Juara Cyber", "desc": "Pion juara cyber bermahkota neon dan medali emas.",
        "rarity": "COMMON", "thumb": "av_08.png", "scale": 1.0,
        "hat": "crown", "extras": [("badge", "GoldTrim"), ("shoulder", "TeamGlow"), ("aura_ring", "TeamGlow")],
    },
    "bajak_dadu": {
        "id": "bajak_dadu", "name": "Bajak Dadu", "desc": "Pion bajak laut dadu bertopi dan ikat pinggang emas.",
        "rarity": "COMMON", "thumb": "av_09.png", "scale": 1.0,
        "hat": "cap", "hat_mat": "DarkArmor", "accent": "GoldTrim",
        "extras": [("belt", "GoldTrim"), ("sword",)],
    },
    "ninja_dadu": {
        "id": "ninja_dadu", "name": "Ninja Dadu", "desc": "Pion ninja lincah berikat kepala dan masker gelap.",
        "rarity": "RARE", "thumb": "av_11.png", "scale": 0.98,
        "body": "DarkArmor", "hat": "bandana", "hat_mat": "TeamPrimary",
        "extras": [("mask", "DarkArmor"), ("belt", "TeamAccent")],
    },
    "penembak_es": {
        "id": "penembak_es", "name": "Penembak Es", "desc": "Pion penembak jitu berbaju es biru kristal.",
        "rarity": "RARE", "thumb": "av_13.png", "scale": 1.0,
        "body": "IceBlue", "accent": "TeamPrimary", "hat": "helmet",
        "extras": [("visor", "NeonCyan"), ("shoulder", "IceBlue")],
    },
    "alkemis_neon": {
        "id": "alkemis_neon", "name": "Alkemis Neon", "desc": "Pion alkemis bertongkat orb neon menyala.",
        "rarity": "RARE", "thumb": "av_14.png", "scale": 1.02,
        "hat": "hood", "hat_mat": "NeonPurple",
        "extras": [("staff", "DarkArmor", "NeonMagenta"), ("belt", "GoldTrim")],
    },
    "kapten_plasma": {
        "id": "kapten_plasma", "name": "Kapten Plasma", "desc": "Pion kapten futuristik berarmor plasma.",
        "rarity": "RARE", "thumb": "av_15.png", "scale": 1.0,
        "body": "TeamPrimary", "hat": "helmet",
        "extras": [("shoulder", "NeonCyan"), ("visor", "TeamGlow"), ("badge", "NeonCyan")],
    },
    "raja_drift": {
        "id": "raja_drift", "name": "Raja Drift", "desc": "Pion raja balap drift bermahkota dan aura api.",
        "rarity": "RARE", "thumb": "av_25.png", "scale": 1.02,
        "hat": "crown", "extras": [("cape", "DeepRed"), ("belt", "GoldTrim"), ("aura_ring", "LavaOrange")],
    },
    "hantu_dadu": {
        "id": "hantu_dadu", "name": "Hantu Dadu", "desc": "Pion hantu tembus pandang bertudung neon.",
        "rarity": "EPIC", "thumb": "av_29.png", "scale": 1.05,
        "body": "PearlWhite", "head": "PearlWhite", "hat": "hood", "hat_mat": "TeamGlow",
        "extras": [("glow_orb", "TeamGlow"), ("aura_ring", "NeonCyan")],
    },
    "shogun_petir": {
        "id": "shogun_petir", "name": "Shogun Petir", "desc": "Pion shogun berarmor gelap dan kilat emas.",
        "rarity": "EPIC", "thumb": "av_30.png", "scale": 1.05,
        "body": "DarkArmor", "hat": "helmet",
        "extras": [("shoulder", "GoldTrim"), ("sword",), ("cape", "DeepRed")],
    },
    "ksatria_emas": {
        "id": "ksatria_emas", "name": "Ksatria Emas", "desc": "Pion ksatria berarmor emas mengkilap.",
        "rarity": "EPIC", "thumb": "av_32.png", "scale": 1.05,
        "body": "GoldTrim", "hat": "helmet",
        "extras": [("shield", "GoldTrim"), ("sword",), ("shoulder", "PearlWhite")],
    },
    "viper_hijau": {
        "id": "viper_hijau", "name": "Viper Hijau", "desc": "Pion ular viper hijau berbisa neon.",
        "rarity": "EPIC", "thumb": "av_34.png", "scale": 1.0,
        "body": "NeonGreen", "head": "NeonGreen", "hat": "horns",
        "extras": [("tail", "NeonGreen"), ("mask", "DarkArmor"), ("glow_orb", "NeonGreen")],
    },
    "idola_bintang": {
        "id": "idola_bintang", "name": "Idola Bintang", "desc": "Pion idola panggung berkilau bintang neon.",
        "rarity": "EPIC", "thumb": "av_35.png", "scale": 1.0,
        "hat": "spike", "hat_mat": "GoldTrim",
        "extras": [("wings", "TeamGlow"), ("badge", "GoldTrim"), ("aura_ring", "NeonMagenta")],
    },
    "pion_bio": {
        "id": "pion_bio", "name": "Pion Bio", "desc": "Pion organik bio-tech berantena dan aura hijau.",
        "rarity": "EPIC", "thumb": "av_37.png", "scale": 1.0,
        "body": "NeonGreen", "hat": "spike", "hat_mat": "NeonGreen",
        "extras": [("antenna", "NeonGreen"), ("shoulder", "TeamAccent")],
    },
    "trisula_laut": {
        "id": "trisula_laut", "name": "Trisula Laut", "desc": "Pion penguasa laut bertirisula emas.",
        "rarity": "EPIC", "thumb": "av_38.png", "scale": 1.05,
        "body": "SeaTeal", "hat": "crown",
        "extras": [("trident",), ("cape", "IceBlue"), ("belt", "GoldTrim")],
    },
    "kaisar_ludo": {
        "id": "kaisar_ludo", "name": "Kaisar Ludo", "desc": "Pion kaisar legendaris bermahkota dan jubah ungu.",
        "rarity": "LEGEND", "thumb": "av_41.png", "scale": 1.10,
        "hat": "crown", "extras": [("cape", "NeonPurple"), ("shoulder", "GoldTrim"),
                                     ("belt", "GoldTrim"), ("glow_orb", "TeamGlow"), ("aura_ring", "GoldTrim")],
    },
    "penguasa_gelap": {
        "id": "penguasa_gelap", "name": "Penguasa Gelap", "desc": "Pion penguasa gelap bertanduk dan aura merah.",
        "rarity": "LEGEND", "thumb": "av_42.png", "scale": 1.10,
        "body": "DarkArmor", "head": "DarkArmor", "hat": "horns",
        "extras": [("cape", "DeepRed"), ("staff", "DarkArmor", "LavaOrange"),
                    ("shoulder", "DeepRed"), ("aura_ring", "LavaOrange")],
    },
}


def mesh_to_arrays(mesh: trimesh.Trimesh):
    mesh = mesh.copy()
    mesh.merge_vertices()
    # ensure normals
    if mesh.vertex_normals is None or len(mesh.vertex_normals) == 0:
        mesh.rezero()
    v = np.asarray(mesh.vertices, dtype=np.float32)
    n = np.asarray(mesh.vertex_normals, dtype=np.float32)
    # trimesh faces are int; glTF wants triangle indices referencing vertices
    f = np.asarray(mesh.faces, dtype=np.uint32).reshape(-1)
    return v, n, f


def build_glb(parts) -> bytes:
    """Build a GLB with multiple primitives / materials under one mesh node PawnRoot."""
    # Collect unique materials in order of first appearance
    mat_order = []
    mat_index = {}
    for _, mname in parts:
        if mname not in mat_index:
            mat_index[mname] = len(mat_order)
            mat_order.append(mname)

    bin_chunks = []
    accessors = []
    buffer_views = []
    primitives = []
    offset = 0

    def align4(x):
        return (x + 3) & ~3

    for mesh, mname in parts:
        try:
            v, n, idx = mesh_to_arrays(mesh)
        except Exception:
            continue
        if len(v) == 0 or len(idx) == 0:
            continue

        # positions
        vbytes = v.tobytes()
        pad = align4(len(vbytes)) - len(vbytes)
        bv_v = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(vbytes), "target": 34962})
        bin_chunks.append(vbytes + b"\x00" * pad)
        amin = v.min(axis=0).tolist()
        amax = v.max(axis=0).tolist()
        acc_v = len(accessors)
        accessors.append({
            "bufferView": bv_v, "componentType": 5126, "count": len(v),
            "type": "VEC3", "max": amax, "min": amin,
        })
        offset += len(vbytes) + pad

        # normals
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

        # indices
        ibytes = idx.astype(np.uint32).tobytes()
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
            "material": mat_index[mname],
        })

    materials = []
    for mname in mat_order:
        color, metal, rough, emis = MATS.get(mname, ([0.7, 0.7, 0.7, 1], 0.1, 0.5, [0, 0, 0]))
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
    # pad blob to 4
    blob += b"\x00" * (align4(len(blob)) - len(blob))

    gltf = {
        "asset": {"version": "2.0", "generator": "3d-ludo-gen_pawns"},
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
    json_bytes += b" " * (align4(len(json_bytes)) - len(json_bytes))

    total_len = 12 + 8 + len(json_bytes) + 8 + len(blob)
    out = bytearray()
    out += b"glTF"
    out += struct.pack("<I", 2)
    out += struct.pack("<I", total_len)
    out += struct.pack("<I", len(json_bytes))
    out += b"JSON"
    out += json_bytes
    out += struct.pack("<I", len(blob))
    out += b"BIN\x00"
    out += blob
    return bytes(out)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    catalog_entries = []
    for key, spec in SPECS.items():
        parts = build_character(spec)
        data = build_glb(parts)
        path = OUT / f"{spec['id']}.glb"
        path.write_bytes(data)
        print(f"wrote {path.name:20s} {len(data):6d} bytes  prims={len(parts)}")
        catalog_entries.append(spec)
    # print catalog snippet
    print("\n--- PawnCatalog entries ---")
    for s in catalog_entries:
        print(f'  {s["id"]}: scale={s["scale"]} rarity={s["rarity"]} thumb={s["thumb"]}')


if __name__ == "__main__":
    main()
