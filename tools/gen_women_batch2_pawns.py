#!/usr/bin/env python3
"""
Generator Batch 2 (6 Karakter Wanita Srikandi & Putri Nusantara .glb) untuk 3D Ludo DLC Global:
  chibi_srikandi, chibi_dewi_sri, chibi_putri_kencana, chibi_nyai_samudra, chibi_pendekar_mawar, chibi_penari_merak
- Menggunakan slot material PBR eksplisit: TeamPrimary, TeamAccent, TeamGlow
  agar warna dominan kostum/gaun/sayap/permata OTOMATIS mengikuti warna base tim (Biru/Merah/Kuning/Hijau)!
- Normalisasi otomatis H = 1.350, Ymin = 0.000.
"""
import math, os, hashlib
import trimesh
from trimesh.transformations import rotation_matrix

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "dlc", "pawns")
os.makedirs(OUT_DIR, exist_ok=True)


def _mat(rgba, metal=0.16, rough=0.34, emissive=None, name=None):
    kw = dict(baseColorFactor=[float(rgba[0]), float(rgba[1]), float(rgba[2]), 1.0], metallicFactor=float(metal), roughnessFactor=float(rough))
    if emissive is not None:
        kw["emissiveFactor"] = [float(x) for x in emissive]
    if name:
        kw["name"] = name
    return trimesh.visual.material.PBRMaterial(**kw)

def _paint(m, rgba, metal=0.16, rough=0.34, emissive=None, name=None):
    m = m.copy()
    m.visual = trimesh.visual.TextureVisuals(material=_mat(rgba, metal, rough, emissive, name))
    return m

def _tp(m): return _paint(m, (0.18, 0.56, 0.96), metal=0.18, rough=0.30, name="TeamPrimary")
def _ta(m): return _paint(m, (0.10, 0.34, 0.74), metal=0.22, rough=0.34, name="TeamAccent")
def _tg(m): return _paint(m, (0.24, 0.90, 1.0), metal=0.15, rough=0.14, emissive=(0.16, 0.60, 0.75), name="TeamGlow")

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

def _capsule(r, h, pos=(0,0,0), rot=(0,0,0), sec=16):
    m = trimesh.creation.capsule(height=h, radius=r, count=[sec, sec])
    m.apply_transform(rotation_matrix(math.radians(90), [1, 0, 0]))
    _rot(m, rot); m.apply_translation(pos); return m

SKIN = (0.99, 0.84, 0.74)
CHEEK = (0.98, 0.54, 0.58)
EYE_DK = (0.07, 0.08, 0.13)
WHITE = (0.97, 0.98, 1.0)
GOLD = (0.98, 0.79, 0.20)
HAIR_DK = (0.12, 0.10, 0.12)
HAIR_SEA = (0.12, 0.58, 0.54)
ROSE = (0.92, 0.16, 0.30)

def _base_girl(p, trim=GOLD):
    p.append(_ta(_cyl(0.36, 0.06, (0, 0.03, 0))))
    p.append(_tg(_torus(0.36, 0.024, (0, 0.056, 0))))
    p.append(_ta(_sphere(0.095, (-0.10, 0.11, 0.03), (0.95, 0.72, 1.25))))
    p.append(_ta(_sphere(0.095, ( 0.10, 0.11, 0.03), (0.95, 0.72, 1.25))))
    p.append(_tp(_cone(0.33, 0.38, (0, 0.29, 0))))
    p.append(_tp(_sphere(0.22, (0, 0.45, 0), (1.0, 1.05, 0.92))))
    p.append(_paint(_torus(0.218, 0.026, (0, 0.36, 0)), trim, metal=0.75, rough=0.18))
    p.append(_tg(_sphere(0.048, (0, 0.36, 0.228), (1.0, 1.0, 0.6))))
    p.append(_tp(_capsule(0.068, 0.14, (-0.27, 0.43, 0.04), rot=(0, 0, 28))))
    p.append(_tp(_capsule(0.068, 0.14, ( 0.27, 0.43, 0.04), rot=(0, 0, -28))))
    p.append(_paint(_sphere(0.060, (-0.32, 0.34, 0.06)), SKIN, rough=0.45))
    p.append(_paint(_sphere(0.060, ( 0.32, 0.34, 0.06)), SKIN, rough=0.45))
    p.append(_paint(_sphere(0.31, (0, 0.80, 0), (1.05, 0.98, 1.0)), SKIN, metal=0.04, rough=0.44))
    for sx in (-1, 1):
        p.append(_paint(_sphere(0.056, (sx * 0.105, 0.79, 0.295), (0.90, 1.18, 0.52)), EYE_DK, metal=0.18, rough=0.08))
        p.append(_paint(_sphere(0.020, (sx * 0.105 + 0.016, 0.818, 0.322)), WHITE, emissive=(0.5, 0.5, 0.5)))
        p.append(_paint(_box((0.055, 0.018, 0.02), (sx * 0.145, 0.835, 0.285), rot=(0, 0, sx * 22)), EYE_DK))
        p.append(_paint(_sphere(0.038, (sx * 0.18, 0.725, 0.265), (1.15, 0.70, 0.42)), CHEEK, rough=0.6))

# 1. Srikandi Panah
def build_srikandi():
    p = []
    _base_girl(p)
    # Konde gelap + 3 tusuk konde emas + melati putih
    p.append(_paint(_sphere(0.335, (0, 0.84, -0.04), (1.06, 1.0, 1.0)), HAIR_DK, rough=0.36))
    p.append(_paint(_sphere(0.16, (0, 1.13, -0.06), (1.15, 0.85, 1.0)), HAIR_DK, rough=0.36))
    for ang in (20, 38, 56):
        p.append(_paint(_cyl(0.014, 0.28, (0.16, 1.18, -0.04), rot=(0, 0, -ang)), GOLD, metal=0.82, rough=0.16))
        p.append(_paint(_sphere(0.036, (0.24 + ang * 0.001, 1.27 - ang * 0.0015, -0.04)), GOLD, metal=0.85, rough=0.15))
    # Busur panah cahaya TeamGlow di depan!
    p.append(_tg(_torus(0.25, 0.026, (0.36, 0.46, 0.14), rot=(90, 0, 0))))
    p.append(_paint(_cyl(0.012, 0.48, (0.36, 0.46, 0.14)), WHITE, emissive=(0.5, 0.8, 1.0)))
    # Tempat anak panah di punggung
    p.append(_ta(_cyl(0.07, 0.34, (-0.16, 0.56, -0.24), rot=(0, 0, 22))))
    return p

# 2. Dewi Sri
def build_dewi_sri():
    p = []
    _base_girl(p)
    p.append(_paint(_sphere(0.33, (0, 0.84, -0.04), (1.06, 1.0, 1.0)), HAIR_DK, rough=0.36))
    # Mahkota bulir padi emas melingkar
    p.append(_paint(_torus(0.31, 0.032, (0, 1.00, 0.0)), GOLD, metal=0.82, rough=0.16))
    for i in range(-3, 4):
        ang = i * 16
        px = math.sin(math.radians(ang)) * 0.28
        py = 1.24 - abs(i) * 0.025
        p.append(_paint(_capsule(0.032, 0.22, (px, py, 0.02), rot=(0, 0, -ang)), GOLD, metal=0.78, rough=0.18, emissive=(0.22, 0.15, 0.02)))
    # Ikatan padi emas menyala di tangan
    p.append(_paint(_capsule(0.065, 0.26, (-0.28, 0.44, 0.18), rot=(20, 0, 32)), GOLD, metal=0.65, rough=0.22, emissive=(0.30, 0.22, 0.03)))
    return p

# 3. Putri Kencana
def build_putri_kencana():
    p = []
    _base_girl(p)
    # Konde tinggi + untaian melati putih + tiara emas
    p.append(_paint(_sphere(0.335, (0, 0.84, -0.04), (1.06, 1.0, 1.0)), HAIR_DK, rough=0.35))
    p.append(_paint(_sphere(0.18, (0, 1.12, -0.04), (1.1, 0.9, 1.0)), HAIR_DK, rough=0.35))
    p.append(_paint(_torus(0.28, 0.026, (0, 1.04, 0.04), rot=(15, 0, 0)), GOLD, metal=0.84, rough=0.15))
    for my in (0.72, 0.82, 0.92):
        p.append(_paint(_sphere(0.038, (-0.31, my, 0.06)), WHITE, rough=0.35))
        p.append(_paint(_sphere(0.038, ( 0.31, my, 0.06)), WHITE, rough=0.35))
    # Kipas lipat emas terbuka di depan dada
    p.append(_paint(_cone(0.22, 0.18, (0.04, 0.45, 0.25), rot=(180, 0, 12), sec=14), GOLD, metal=0.80, rough=0.18))
    return p

# 4. Ratu Samudra
def build_nyai_samudra():
    p = []
    _base_girl(p)
    # Rambut gelombang biru-toska laut
    p.append(_paint(_sphere(0.35, (0, 0.85, -0.05), (1.12, 1.04, 1.02)), HAIR_SEA, rough=0.32))
    for sx in (-1, 1):
        p.append(_paint(_sphere(0.16, (sx * 0.32, 0.66, -0.04), (0.95, 1.25, 0.9)), HAIR_SEA, rough=0.32))
        # Selendang ombak TeamGlow melayang di samping!
        p.append(_tg(_capsule(0.055, 0.34, (sx * 0.38, 0.36, 0.02), rot=(0, 0, sx * 55))))
    # Mahkota karang emas + mutiara putih
    p.append(_paint(_torus(0.31, 0.028, (0, 1.02, 0.01)), GOLD, metal=0.82, rough=0.16))
    for i in range(-2, 3):
        p.append(_paint(_capsule(0.032, 0.24, (i * 0.11, 1.20 - abs(i) * 0.03, 0.04), rot=(0, 0, -i * 18)), GOLD, metal=0.80, rough=0.18))
    p.append(_paint(_sphere(0.062, (0, 1.08, 0.30)), WHITE, metal=0.25, rough=0.12))
    return p

# 5. Putri Mawar (chibi_pendekar_mawar)
def build_putri_mawar():
    p = []
    _base_girl(p)
    # Rambut gelombang gelap panjang
    p.append(_paint(_sphere(0.35, (0, 0.85, -0.05), (1.12, 1.04, 1.02)), HAIR_DK, rough=0.36))
    for sx in (-1, 1):
        p.append(_paint(_sphere(0.16, (sx * 0.31, 0.66, -0.04), (0.95, 1.25, 0.9)), HAIR_DK, rough=0.36))
    # Bunga mawar merah besar di sisi rambut!
    p.append(_paint(_sphere(0.13, (0.24, 1.06, 0.14), (1.15, 0.95, 0.85)), ROSE, rough=0.35))
    p.append(_paint(_torus(0.10, 0.035, (0.25, 1.06, 0.18), rot=(70, -25, 0)), (0.78, 0.08, 0.22), rough=0.35))
    # Tongkat mawar emas menyala di tangan kanan
    p.append(_paint(_cyl(0.018, 0.36, (0.34, 0.48, 0.12), rot=(0, 0, -18)), GOLD, metal=0.80, rough=0.18))
    p.append(_tg(_sphere(0.075, (0.40, 0.66, 0.12))))
    return p

# 6. Penari Merak
def build_penari_merak():
    p = []
    _base_girl(p)
    p.append(_paint(_sphere(0.33, (0, 0.84, -0.04), (1.06, 1.0, 1.0)), HAIR_DK, rough=0.36))
    # Mahkota emas + kipas 7 bulu merak berkilau (TeamPrimary + TeamGlow!)
    p.append(_paint(_torus(0.31, 0.034, (0, 1.00, 0.01)), GOLD, metal=0.84, rough=0.16))
    for i in range(-3, 4):
        ang = i * 18
        px = math.sin(math.radians(ang)) * 0.34
        py = 1.26 - abs(i) * 0.035
        p.append(_tp(_sphere(0.085, (px, py, -0.02), (0.72, 1.55, 0.35), rot=(0, 0, -ang))))
        p.append(_tg(_sphere(0.040, (px * 1.08, py + 0.05, 0.02), (0.8, 1.1, 0.4))))
    # Sayap selendang penari merak kiri-kanan (TeamPrimary + TeamGlow)
    for sx in (-1, 1):
        p.append(_tp(_sphere(0.22, (sx * 0.42, 0.42, -0.10), (1.35, 0.85, 0.24), rot=(0, 0, sx * 18))))
        p.append(_tg(_sphere(0.065, (sx * 0.54, 0.44, -0.06))))
    return p

BUILDERS = [
    ("chibi_srikandi",       build_srikandi),
    ("chibi_dewi_sri",       build_dewi_sri),
    ("chibi_putri_kencana",  build_putri_kencana),
    ("chibi_nyai_samudra",   build_nyai_samudra),
    ("chibi_pendekar_mawar", build_putri_mawar),
    ("chibi_penari_merak",   build_penari_merak),
]

for cid, fn in BUILDERS:
    sc = trimesh.Scene()
    for i, m in enumerate(fn()):
        sc.add_geometry(m, node_name=f"{cid}_{i}")
    b = sc.bounds
    h = max(1e-4, b[1][1] - b[0][1])
    cx, cz = 0.5 * (b[0][0] + b[1][0]), 0.5 * (b[0][2] + b[1][2])
    s = 1.35 / h
    for g in sc.geometry.values():
        g.apply_translation([-cx, -b[0][1], -cz])
        g.apply_scale(s)
    out_p = os.path.join(OUT_DIR, f"{cid}.glb")
    sc.export(out_p)
    raw = open(out_p, "rb").read()
    assert raw[:4] == b"glTF"
    nb = sc.bounds
    print(f"OK {cid:22s} | {len(raw):7d} bytes | H={nb[1][1]-nb[0][1]:.3f} Ymin={nb[0][1]:.3f} | sha256={hashlib.sha256(raw).hexdigest()}")
