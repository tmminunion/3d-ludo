#!/usr/bin/env python3
"""
Generator 10 Karakter Wanita Kategori Gothic (.glb) langsung ke CORE:
  chibi_goth_velvet, chibi_goth_raven, chibi_goth_rose, chibi_goth_doll, chibi_goth_violin,
  chibi_goth_lantern, chibi_goth_butterfly, chibi_goth_clockwork, chibi_goth_parasol, chibi_goth_amethyst
- Material PBR normal estetik (TANPA emission glow).
- Slot material eksplisit: TeamPrimary, TeamAccent, TeamGlow agar gaun/mantel/aksen dominan
  otomatis mengikuti warna base tim (Biru/Merah/Kuning/Hijau).
- Normalisasi otomatis H = 1.350, Ymin = 0.000.
"""
import math, os
import trimesh
from trimesh.transformations import rotation_matrix

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "pawns")
os.makedirs(OUT_DIR, exist_ok=True)

SKIN = (0.98, 0.87, 0.82)
BLUSH = (0.94, 0.56, 0.62)
WHITE = (0.97, 0.98, 1.0)
LACE = (0.92, 0.91, 0.95)
GOLD = (0.92, 0.75, 0.28)
BRASS = (0.78, 0.58, 0.24)
SILVER = (0.86, 0.89, 0.94)
OBSIDIAN = (0.11, 0.10, 0.14)
CRIMSON = (0.68, 0.10, 0.20)
WOOD_DARK = (0.28, 0.12, 0.18)

def _mat(rgba, metal=0.10, rough=0.40, name=None):
    kw = dict(
        baseColorFactor=[float(rgba[0]), float(rgba[1]), float(rgba[2]), 1.0],
        metallicFactor=float(metal),
        roughnessFactor=float(rough),
    )
    if name:
        kw["name"] = name
    return trimesh.visual.material.PBRMaterial(**kw)

def _paint(m, rgba, metal=0.10, rough=0.40, name=None):
    m = m.copy()
    m.visual = trimesh.visual.TextureVisuals(material=_mat(rgba, metal, rough, name))
    return m

def _tp(m): return _paint(m, (0.26, 0.18, 0.56), metal=0.08, rough=0.40, name="TeamPrimary")
def _ta(m): return _paint(m, (0.14, 0.10, 0.34), metal=0.14, rough=0.36, name="TeamAccent")
def _tg(m): return _paint(m, (0.66, 0.42, 0.92), metal=0.24, rough=0.22, name="TeamGlow")
def _gold(m): return _paint(m, GOLD, metal=0.78, rough=0.24)
def _silver(m): return _paint(m, SILVER, metal=0.74, rough=0.25)
def _lace(m): return _paint(m, LACE, metal=0.02, rough=0.52)

def _rot(m, rot):
    for ax, ang in enumerate(rot):
        if ang:
            m.apply_transform(rotation_matrix(math.radians(ang), [1 if ax==0 else 0, 1 if ax==1 else 0, 1 if ax==2 else 0]))
    return m

def _sphere(r, pos=(0,0,0), scale=(1,1,1), rot=(0,0,0), sub=3):
    m = trimesh.creation.icosphere(subdivisions=sub, radius=r)
    if scale != (1,1,1): m.apply_scale(scale)
    _rot(m, rot); m.apply_translation(pos); return m

def _cyl(r, h, pos=(0,0,0), rot=(0,0,0), sec=24):
    m = trimesh.creation.cylinder(radius=r, height=h, sections=sec)
    m.apply_transform(rotation_matrix(math.radians(90), [1, 0, 0]))
    _rot(m, rot); m.apply_translation(pos); return m

def _cone(r, h, pos=(0,0,0), rot=(0,0,0), sec=22):
    m = trimesh.creation.cone(radius=r, height=h, sections=sec)
    m.apply_transform(rotation_matrix(math.radians(-90), [1, 0, 0]))
    _rot(m, rot); m.apply_translation(pos); return m

def _torus(R, r, pos=(0,0,0), rot=(0,0,0), sec=28):
    m = trimesh.creation.torus(major_radius=R, minor_radius=r, major_sections=sec, minor_sections=14)
    m.apply_transform(rotation_matrix(math.radians(90), [1, 0, 0]))
    _rot(m, rot); m.apply_translation(pos); return m

def _box(ext, pos=(0,0,0), rot=(0,0,0)):
    m = trimesh.creation.box(extents=ext)
    _rot(m, rot); m.apply_translation(pos); return m

def _base_goth(parts, hair_col, trim_fn=_silver, eye_col=(0.38, 0.10, 0.30), skirt_w=0.35):
    parts.append(_ta(_cyl(0.36, 0.08, (0, 0.04, 0))))
    parts.append(trim_fn(_torus(0.355, 0.020, (0, 0.08, 0))))
    for sx in (-0.11, 0.11):
        parts.append(_paint(_sphere(0.082, (sx, 0.12, 0.04), (0.95, 0.72, 1.22), sub=2), OBSIDIAN, 0.18, 0.34))
    # Gaun gothic berlapis dominan TeamPrimary + renda bawah
    parts.append(_tp(_cone(skirt_w, 0.56, (0, 0.13, 0), sec=26)))
    parts.append(_lace(_torus(skirt_w * 0.90, 0.022, (0, 0.17, 0))))
    parts.append(trim_fn(_torus(skirt_w * 0.72, 0.016, (0, 0.28, 0))))
    parts.append(_tp(_cyl(0.175, 0.24, (0, 0.50, 0), sec=22)))
    parts.append(_ta(_torus(0.18, 0.026, (0, 0.42, 0))))
    parts.append(_lace(_torus(0.175, 0.022, (0, 0.60, 0))))
    for sx in (-1, 1):
        parts.append(_tp(_sphere(0.092, (sx*0.245, 0.50, 0.03), (0.86, 1.12, 0.86), rot=(0, 0, sx*22), sub=2)))
        parts.append(_lace(_torus(0.068, 0.016, (sx*0.275, 0.43, 0.05), rot=(0, 0, sx*22))))
        parts.append(_paint(_sphere(0.060, (sx*0.285, 0.38, 0.07), sub=2), SKIN, 0.02, 0.48))
    parts.append(_paint(_sphere(0.298, (0, 0.90, 0), (1.03, 0.97, 0.98), sub=3), SKIN, 0.02, 0.46))
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.058, (sx*0.11, 0.91, 0.264), (0.95, 1.12, 0.60), sub=2), eye_col, 0.08, 0.22))
        parts.append(_paint(_sphere(0.020, (sx*0.095, 0.935, 0.294), sub=1), WHITE, 0.0, 0.20))
        parts.append(_paint(_sphere(0.040, (sx*0.18, 0.84, 0.244), (1.15, 0.65, 0.45), sub=1), BLUSH, 0.0, 0.55))
    parts.append(_paint(_sphere(0.316, (0, 0.94, -0.025), (1.04, 0.99, 1.02), sub=3), hair_col, 0.06, 0.36))
    for bx in (-0.14, 0.0, 0.14):
        parts.append(_paint(_cone(0.09, 0.18, (bx, 1.06, 0.22), rot=(155, 0, -bx*120), sec=14), hair_col, 0.06, 0.36))

def _export(parts, pid):
    scene = trimesh.Scene()
    for i, p in enumerate(parts):
        scene.add_geometry(p, node_name=f"p{i}", geom_name=f"g{i}")
    b = scene.bounds
    h = b[1][1] - b[0][1]
    sc = 1.350 / h if h > 1e-4 else 1.0
    cx = 0.5 * (b[0][0] + b[1][0])
    cz = 0.5 * (b[0][2] + b[1][2])
    ymin = b[0][1]
    for g in scene.geometry.values():
        g.apply_translation([-cx, -ymin, -cz])
        g.apply_scale(sc)
    out_path = os.path.join(OUT_DIR, f"{pid}.glb")
    scene.export(out_path)
    b2 = scene.bounds
    sz = os.path.getsize(out_path) // 1024
    print(f"OK {pid:22s} {sz:3d}KB  H={b2[1][1]-b2[0][1]:.3f}  Ymin={b2[0][1]:.3f}")

def build_goth_velvet():
    parts = []
    hair = (0.10, 0.10, 0.13)
    _base_goth(parts, hair, _gold, eye_col=(0.56, 0.10, 0.28))
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.14, (sx*0.30, 0.78, -0.03), (0.82, 1.48, 0.90), sub=3), hair, 0.06, 0.36))
    # Topi mini top-hat miring kanan + mawar merah & pita emas
    parts.append(_tp(_cyl(0.13, 0.18, (0.16, 1.28, 0.03), rot=(0, 0, -22), sec=20)))
    parts.append(_ta(_cyl(0.20, 0.026, (0.13, 1.20, 0.03), rot=(0, 0, -22), sec=22)))
    parts.append(_gold(_torus(0.135, 0.018, (0.14, 1.22, 0.03), rot=(0, 0, -22))))
    parts.append(_paint(_sphere(0.055, (0.21, 1.22, 0.13), sub=2), CRIMSON, 0.06, 0.38))
    _export(parts, "chibi_goth_velvet")

def build_goth_raven():
    parts = []
    hair = (0.09, 0.09, 0.12)
    _base_goth(parts, hair, _silver, eye_col=(0.36, 0.24, 0.56))
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.125, (sx*0.27, 0.80, -0.02), (0.78, 1.24, 0.92), sub=3), hair, 0.06, 0.36))
    # Mahkota perak + bulu gagak kipas
    parts.append(_silver(_torus(0.28, 0.024, (0, 1.12, 0.02), rot=(-10, 0, 0))))
    for ang in (-50, -28, -8, 12, 32, 52):
        rad = math.radians(ang)
        parts.append(_ta(_sphere(0.12, (math.sin(rad)*0.24, 1.25 + math.cos(rad)*0.08, -0.04), (0.45, 1.45, 0.25), rot=(0, 0, -ang), sub=2)))
    # Kerah jubah tinggi gothic
    parts.append(_tp(_cone(0.30, 0.22, (0, 0.56, -0.02), rot=(180, 0, 0), sec=22)))
    parts.append(_tg(_sphere(0.045, (0, 0.59, 0.20), (0.85, 1.15, 0.55), sub=2)))
    _export(parts, "chibi_goth_raven")

def build_goth_rose():
    parts = []
    hair = (0.34, 0.10, 0.16)
    _base_goth(parts, hair, _silver, eye_col=(0.56, 0.08, 0.20))
    # Twin drill curls samping
    for sx in (-1, 1):
        for ky, rr in ((0.88, 0.115), (0.72, 0.105), (0.58, 0.088)):
            parts.append(_paint(_sphere(rr, (sx*0.33, ky, -0.02), (0.92, 0.92, 0.92), sub=2), hair, 0.06, 0.36))
    # Bando renda + mawar kembar kiri kanan
    parts.append(_lace(_torus(0.315, 0.032, (0, 1.07, 0.02), rot=(-8, 0, 0))))
    for sx in (-1, 1):
        parts.append(_tp(_sphere(0.075, (sx*0.24, 1.13, 0.12), sub=2)))
        parts.append(_ta(_sphere(0.055, (sx*0.30, 1.04, 0.10), sub=2)))
    _export(parts, "chibi_goth_rose")

def build_goth_doll():
    parts = []
    hair = (0.88, 0.90, 0.94)
    _base_goth(parts, hair, _silver, eye_col=(0.18, 0.32, 0.68), skirt_w=0.37)
    # Twin ringlet curls perak
    for sx in (-1, 1):
        for ky, rr in ((0.84, 0.11), (0.68, 0.10), (0.54, 0.085)):
            parts.append(_paint(_sphere(rr, (sx*0.33, ky, -0.02), sub=2), hair, 0.06, 0.34))
    # Bonnet gothic renda besar + pita samping
    parts.append(_tp(_torus(0.34, 0.062, (0, 1.02, -0.02), rot=(0, 90, 90))))
    parts.append(_lace(_torus(0.38, 0.038, (0, 1.02, 0.02), rot=(0, 90, 90))))
    for sx in (-1, 1):
        parts.append(_ta(_box((0.08, 0.10, 0.05), (sx*0.34, 0.96, 0.12), rot=(0, 0, sx*15))))
    _export(parts, "chibi_goth_doll")

def build_goth_violin():
    parts = []
    hair = (0.24, 0.16, 0.42)
    _base_goth(parts, hair, _silver, eye_col=(0.42, 0.18, 0.68), skirt_w=0.30)
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.14, (sx*0.30, 0.78, -0.04), (0.82, 1.44, 0.90), sub=3), hair, 0.06, 0.36))
    # Sirkam perak di rambut kiri
    parts.append(_silver(_sphere(0.085, (-0.22, 1.12, 0.12), (0.75, 1.25, 0.35), rot=(0, 0, 22), sub=2)))
    # Biola mini gothic di depan badan + busur perak
    parts.append(_paint(_sphere(0.11, (0.10, 0.48, 0.22), (0.78, 1.18, 0.36), rot=(0, 0, -55), sub=2), WOOD_DARK, 0.16, 0.28))
    parts.append(_paint(_cyl(0.018, 0.26, (0.24, 0.41, 0.23), rot=(0, 0, 55), sec=12), OBSIDIAN, 0.14, 0.34))
    parts.append(_silver(_cyl(0.010, 0.36, (0.04, 0.50, 0.26), rot=(0, 0, -35), sec=10)))
    _export(parts, "chibi_goth_violin")

def build_goth_lantern():
    parts = []
    hair = (0.78, 0.80, 0.85)
    _base_goth(parts, hair, _gold, eye_col=(0.68, 0.40, 0.10))
    # Tudung jubah gothic besar menyelubungi kepala (TeamPrimary + list emas)
    parts.append(_tp(_sphere(0.385, (0, 0.94, -0.04), (1.04, 1.06, 0.96), sub=3)))
    parts.append(_gold(_torus(0.345, 0.022, (0, 0.93, 0.18), rot=(90, 0, 0))))
    parts.append(_tp(_cone(0.34, 0.26, (0, 0.52, -0.02), sec=24)))
    # Lentera antik kuningan di tangan kanan
    parts.append(_paint(_cyl(0.075, 0.14, (-0.24, 0.36, 0.22), sec=6), BRASS, 0.72, 0.28))
    parts.append(_tg(_cyl(0.058, 0.09, (-0.24, 0.36, 0.22), sec=6)))
    parts.append(_paint(_cone(0.088, 0.08, (-0.24, 0.43, 0.22), sec=6), BRASS, 0.72, 0.28))
    _export(parts, "chibi_goth_lantern")

def build_goth_butterfly():
    parts = []
    hair = (0.16, 0.16, 0.34)
    _base_goth(parts, hair, _silver, eye_col=(0.18, 0.30, 0.68))
    # Twin buns indigo + jepit kupu-kupu perak
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.145, (sx*0.25, 1.16, -0.02), sub=3), hair, 0.06, 0.36))
        parts.append(_silver(_sphere(0.068, (sx*0.23, 1.16, 0.11), (1.25, 0.75, 0.35), rot=(0, 0, -sx*22), sub=2)))
    # Sayap kupu-kupu malam besar (TeamPrimary + TeamGlow + list perak)
    for sx in (-1, 1):
        parts.append(_tp(_sphere(0.24, (sx*0.36, 0.64, -0.22), (1.18, 0.85, 0.16), rot=(10, -sx*20, sx*22), sub=3)))
        parts.append(_tg(_sphere(0.15, (sx*0.36, 0.65, -0.20), (1.05, 0.72, 0.18), rot=(10, -sx*20, sx*22), sub=2)))
        parts.append(_ta(_sphere(0.16, (sx*0.27, 0.42, -0.22), (0.95, 0.78, 0.16), rot=(10, -sx*16, -sx*18), sub=2)))
    _export(parts, "chibi_goth_butterfly")

def build_goth_clockwork():
    parts = []
    hair = (0.22, 0.14, 0.12)
    _base_goth(parts, hair, _gold, eye_col=(0.56, 0.30, 0.08))
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.14, (sx*0.30, 0.78, -0.03), (0.84, 1.42, 0.90), sub=3), hair, 0.06, 0.36))
    # Topi mini top-hat + roda gigi kuningan (clockwork)
    parts.append(_ta(_cyl(0.13, 0.18, (0.16, 1.28, 0.03), rot=(0, 0, -20), sec=20)))
    parts.append(_tp(_cyl(0.20, 0.026, (0.13, 1.20, 0.03), rot=(0, 0, -20), sec=22)))
    for gx, gy, gr in ((0.18, 1.26, 0.052), (0.25, 1.29, 0.042), (0.13, 1.31, 0.034)):
        parts.append(_paint(_torus(gr, 0.012, (gx, gy, 0.14), rot=(90, 0, 0)), BRASS, 0.78, 0.25))
    # Jam saku kuningan di dada kiri
    parts.append(_gold(_cyl(0.062, 0.024, (0.12, 0.47, 0.21), rot=(90, 0, 0), sec=18)))
    parts.append(_paint(_cyl(0.046, 0.028, (0.12, 0.47, 0.215), rot=(90, 0, 0), sec=16), WHITE, 0.04, 0.30))
    _export(parts, "chibi_goth_clockwork")

def build_goth_parasol():
    parts = []
    hair = (0.09, 0.09, 0.12)
    _base_goth(parts, hair, _silver, eye_col=(0.56, 0.10, 0.28), skirt_w=0.37)
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.13, (sx*0.29, 0.78, -0.03), (0.76, 1.45, 0.88), sub=3), hair, 0.06, 0.34))
    # Bando renda perak
    parts.append(_lace(_torus(0.315, 0.026, (0, 1.08, 0.01), rot=(-8, 0, 0))))
    # Payung renda gothic miring di belakang bahu kanan
    parts.append(_paint(_cyl(0.018, 0.76, (-0.22, 0.72, -0.10), rot=(-12, 0, 26), sec=12), OBSIDIAN, 0.20, 0.32))
    parts.append(_tp(_cone(0.34, 0.18, (-0.34, 1.02, -0.18), rot=(-12, 0, 26), sec=24)))
    parts.append(_lace(_torus(0.33, 0.022, (-0.34, 1.00, -0.18), rot=(-12, 0, 26))))
    _export(parts, "chibi_goth_parasol")

def build_goth_amethyst():
    parts = []
    hair = (0.18, 0.12, 0.26)
    _base_goth(parts, hair, _silver, eye_col=(0.44, 0.16, 0.74), skirt_w=0.36)
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.14, (sx*0.30, 0.78, -0.04), (0.82, 1.46, 0.90), sub=3), hair, 0.06, 0.36))
    # Mahkota filigree perak + batu permata kecubung glossy (TeamGlow)
    parts.append(_silver(_torus(0.28, 0.024, (0, 1.12, 0.0), rot=(-6, 0, 0))))
    for ang, hh in ((-48, 0.11), (-24, 0.15), (0, 0.20), (24, 0.15), (48, 0.11)):
        rad = math.radians(ang)
        parts.append(_silver(_cone(0.036, hh, (math.sin(rad)*0.27, 1.12, math.cos(rad)*0.27), sec=12)))
    for ang, rr in ((-32, 0.042), (0, 0.062), (32, 0.042)):
        rad = math.radians(ang)
        parts.append(_tg(_sphere(rr, (math.sin(rad)*0.28, 1.19 + (0.03 if ang==0 else 0), math.cos(rad)*0.28), (0.80, 1.25, 0.55), sub=2)))
    parts.append(_tg(_sphere(0.042, (0, 0.59, 0.20), (0.85, 1.15, 0.55), sub=2)))
    _export(parts, "chibi_goth_amethyst")

if __name__ == "__main__":
    build_goth_velvet()
    build_goth_raven()
    build_goth_rose()
    build_goth_doll()
    build_goth_violin()
    build_goth_lantern()
    build_goth_butterfly()
    build_goth_clockwork()
    build_goth_parasol()
    build_goth_amethyst()
    print("Gothic 10 CORE complete!")
