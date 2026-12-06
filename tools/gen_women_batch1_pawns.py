#!/usr/bin/env python3
"""
Generator Batch 1 (6 Karakter Wanita Chibi .glb) untuk 3D Ludo DLC Global:
  chibi_cleopatra, chibi_medusa, chibi_athena, chibi_aurora, chibi_freya, chibi_artemis
- Menggunakan nama material PBR eksplisit: TeamPrimary, TeamAccent, TeamGlow
  agar warna dominan gaun/armor/jubah/permata OTOMATIS mengikuti warna base tim (Biru/Merah/Kuning/Hijau)!
- Semua silinder/kerucut/torus diputar ke sumbu-Y (upright) — bebas bug roda vertikal.
- Normalisasi otomatis H = 1.350, Ymin = 0.000.
"""
import math, os, hashlib
import trimesh
from trimesh.transformations import rotation_matrix

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "dlc", "pawns")
os.makedirs(OUT_DIR, exist_ok=True)


def _mat(rgba, metal=0.16, rough=0.34, emissive=None, name=None):
    kw = dict(
        baseColorFactor=[float(rgba[0]), float(rgba[1]), float(rgba[2]), 1.0],
        metallicFactor=float(metal),
        roughnessFactor=float(rough),
    )
    if emissive is not None:
        kw["emissiveFactor"] = [float(x) for x in emissive]
    if name:
        kw["name"] = name
    return trimesh.visual.material.PBRMaterial(**kw)


def _paint(m, rgba, metal=0.16, rough=0.34, emissive=None, name=None):
    m = m.copy()
    m.visual = trimesh.visual.TextureVisuals(material=_mat(rgba, metal, rough, emissive, name))
    return m


def _team_primary(m, fallback=(0.18, 0.56, 0.96), metal=0.18, rough=0.30):
    return _paint(m, fallback, metal=metal, rough=rough, name="TeamPrimary")


def _team_accent(m, fallback=(0.10, 0.34, 0.74), metal=0.22, rough=0.34):
    return _paint(m, fallback, metal=metal, rough=rough, name="TeamAccent")


def _team_glow(m, fallback=(0.24, 0.90, 1.0), metal=0.15, rough=0.14):
    return _paint(m, fallback, metal=metal, rough=rough, emissive=(fallback[0]*0.65, fallback[1]*0.65, fallback[2]*0.65), name="TeamGlow")


def _sphere(r, pos=(0,0,0), scale=(1,1,1), rot=(0,0,0), sub=3):
    m = trimesh.creation.icosphere(subdivisions=sub, radius=r)
    if scale != (1,1,1):
        m.apply_scale(scale)
    for ax, ang in enumerate(rot):
        if ang:
            m.apply_transform(rotation_matrix(math.radians(ang), [1 if ax==0 else 0, 1 if ax==1 else 0, 1 if ax==2 else 0]))
    m.apply_translation(pos)
    return m


def _cyl(r, h, pos=(0,0,0), rot=(0,0,0), sec=24):
    m = trimesh.creation.cylinder(radius=r, height=h, sections=sec)
    m.apply_transform(rotation_matrix(math.radians(90), [1, 0, 0]))
    for ax, ang in enumerate(rot):
        if ang:
            m.apply_transform(rotation_matrix(math.radians(ang), [1 if ax==0 else 0, 1 if ax==1 else 0, 1 if ax==2 else 0]))
    m.apply_translation(pos)
    return m


def _cone(r, h, pos=(0,0,0), rot=(0,0,0), sec=22):
    m = trimesh.creation.cone(radius=r, height=h, sections=sec)
    m.apply_transform(rotation_matrix(math.radians(-90), [1, 0, 0]))
    for ax, ang in enumerate(rot):
        if ang:
            m.apply_transform(rotation_matrix(math.radians(ang), [1 if ax==0 else 0, 1 if ax==1 else 0, 1 if ax==2 else 0]))
    m.apply_translation(pos)
    return m


def _torus(R, r, pos=(0,0,0), rot=(0,0,0), sec=28):
    m = trimesh.creation.torus(major_radius=R, minor_radius=r, major_sections=sec, minor_sections=14)
    m.apply_transform(rotation_matrix(math.radians(90), [1, 0, 0]))
    for ax, ang in enumerate(rot):
        if ang:
            m.apply_transform(rotation_matrix(math.radians(ang), [1 if ax==0 else 0, 1 if ax==1 else 0, 1 if ax==2 else 0]))
    m.apply_translation(pos)
    return m


def _box(ext, pos=(0,0,0), rot=(0,0,0)):
    m = trimesh.creation.box(extents=ext)
    for ax, ang in enumerate(rot):
        if ang:
            m.apply_transform(rotation_matrix(math.radians(ang), [1 if ax==0 else 0, 1 if ax==1 else 0, 1 if ax==2 else 0]))
    m.apply_translation(pos)
    return m


def _capsule(r, h, pos=(0,0,0), rot=(0,0,0), sec=16):
    m = trimesh.creation.capsule(height=h, radius=r, count=[sec, sec])
    m.apply_transform(rotation_matrix(math.radians(90), [1, 0, 0]))
    for ax, ang in enumerate(rot):
        if ang:
            m.apply_transform(rotation_matrix(math.radians(ang), [1 if ax==0 else 0, 1 if ax==1 else 0, 1 if ax==2 else 0]))
    m.apply_translation(pos)
    return m


SKIN = (0.99, 0.84, 0.74)
CHEEK = (0.98, 0.54, 0.58)
EYE_DK = (0.07, 0.08, 0.13)
WHITE = (0.97, 0.98, 1.0)
GOLD = (0.98, 0.79, 0.20)
SILVER = (0.86, 0.90, 0.96)
HAIR_BLACK = (0.09, 0.10, 0.14)
HAIR_BLONDE = (0.96, 0.78, 0.30)
HAIR_SILVER = (0.90, 0.94, 1.0)
HAIR_ROSE = (0.94, 0.60, 0.58)
SNAKE_GREEN = (0.16, 0.72, 0.44)


def _female_base(p, skin=SKIN, trim_col=GOLD, cape=True):
    # Pedestal dasar datar dominan TeamAccent + cincin neon TeamGlow
    p.append(_team_accent(_cyl(0.36, 0.06, (0, 0.03, 0))))
    p.append(_team_glow(_torus(0.36, 0.024, (0, 0.056, 0))))
    # Sepatu chibi manis (TeamAccent)
    p.append(_team_accent(_sphere(0.095, (-0.10, 0.11, 0.03), (0.95, 0.72, 1.25))))
    p.append(_team_accent(_sphere(0.095, ( 0.10, 0.11, 0.03), (0.95, 0.72, 1.25))))
    # Gaun / rok mengembang dominan TeamPrimary!
    p.append(_team_primary(_cone(0.32, 0.36, (0, 0.28, 0))))
    p.append(_team_primary(_sphere(0.22, (0, 0.44, 0), (1.0, 1.05, 0.92))))
    # Sabuk emas/perak & permata TeamGlow
    p.append(_paint(_torus(0.215, 0.026, (0, 0.36, 0)), trim_col, metal=0.72, rough=0.20))
    p.append(_team_glow(_sphere(0.048, (0, 0.36, 0.225), (1.0, 1.0, 0.6))))
    # Lengan baju TeamPrimary + tangan kulit
    p.append(_team_primary(_capsule(0.068, 0.14, (-0.27, 0.43, 0.04), rot=(0, 0, 28))))
    p.append(_team_primary(_capsule(0.068, 0.14, ( 0.27, 0.43, 0.04), rot=(0, 0, -28))))
    p.append(_paint(_sphere(0.060, (-0.32, 0.34, 0.06)), skin, rough=0.45))
    p.append(_paint(_sphere(0.060, ( 0.32, 0.34, 0.06)), skin, rough=0.45))
    if cape:
        p.append(_team_accent(_box((0.40, 0.36, 0.05), (0, 0.34, -0.22), rot=(14, 0, 0))))
    # Kepala chibi proporsional
    p.append(_paint(_sphere(0.31, (0, 0.80, 0), (1.05, 0.98, 1.0)), skin, metal=0.04, rough=0.44))


def _chibi_face(p, eye_col=EYE_DK, glow_eye=None):
    for sx in (-1, 1):
        p.append(_paint(_sphere(0.056, (sx * 0.105, 0.79, 0.295), (0.90, 1.18, 0.52)), eye_col, metal=0.18, rough=0.08, emissive=glow_eye))
        p.append(_paint(_sphere(0.020, (sx * 0.105 + 0.016, 0.818, 0.322)), WHITE, emissive=(0.5, 0.5, 0.5)))
        # Bulu mata lentik kecil
        p.append(_paint(_box((0.055, 0.018, 0.02), (sx * 0.145, 0.835, 0.285), rot=(0, 0, sx * 22)), EYE_DK))
        # Pipi merona
        p.append(_paint(_sphere(0.038, (sx * 0.18, 0.725, 0.265), (1.15, 0.70, 0.42)), CHEEK, rough=0.6))


# 1. Cleopatra
def build_cleopatra():
    p = []
    _female_base(p, SKIN, GOLD, cape=True)
    _chibi_face(p)
    # Kerah lebar Mesir (TeamPrimary + emas + permata TeamGlow)
    p.append(_paint(_torus(0.24, 0.045, (0, 0.54, 0)), GOLD, metal=0.78, rough=0.18))
    p.append(_team_glow(_sphere(0.045, (0, 0.53, 0.265), (1.0, 1.2, 0.6))))
    # Rambut bob hitam rata khas Cleopatra + manik emas
    p.append(_paint(_sphere(0.335, (0, 0.84, -0.04), (1.08, 1.02, 1.02)), HAIR_BLACK, rough=0.32))
    for sx in (-1, 1):
        p.append(_paint(_capsule(0.11, 0.26, (sx * 0.28, 0.72, 0.02), rot=(0, 0, sx * 8)), HAIR_BLACK, rough=0.32))
        p.append(_paint(_sphere(0.032, (sx * 0.31, 0.62, 0.12)), GOLD, metal=0.8, rough=0.18))
    # Poni rata depan
    p.append(_paint(_box((0.46, 0.14, 0.14), (0, 0.96, 0.24)), HAIR_BLACK, rough=0.32))
    # Mahkota diadem emas + kobra Uraeus emas di dahi
    p.append(_paint(_torus(0.32, 0.030, (0, 0.99, 0.01)), GOLD, metal=0.82, rough=0.16))
    p.append(_paint(_sphere(0.075, (0, 1.08, 0.31), (1.1, 1.35, 0.65)), GOLD, metal=0.85, rough=0.15))
    p.append(_team_glow(_sphere(0.035, (0, 1.08, 0.35))))
    return p


# 2. Medusa
def build_medusa():
    p = []
    _female_base(p, SKIN, GOLD, cape=True)
    _chibi_face(p, eye_col=(0.24, 0.92, 0.36), glow_eye=(0.14, 0.65, 0.18))
    # Tiara Yunani emas + permata TeamGlow
    p.append(_paint(_torus(0.32, 0.028, (0, 0.98, 0.01)), GOLD, metal=0.82, rough=0.16))
    p.append(_team_glow(_box((0.08, 0.10, 0.05), (0, 1.03, 0.32), rot=(0, 0, 45))))
    # Rambut ular melingkar khas Medusa (hijau zamrud + aksen TeamPrimary & emas)
    p.append(_paint(_sphere(0.33, (0, 0.85, -0.05), (1.06, 1.0, 1.0)), SNAKE_GREEN, rough=0.30))
    for i in range(8):
        ang = (i / 8.0) * TAU if hasattr(math, "tau") else (i / 8.0) * 2.0 * math.pi
        if abs(math.sin(ang)) < 0.2 and math.cos(ang) > 0:
            continue
        sx = math.sin(ang) * 0.36
        sz = math.cos(ang) * 0.30 - 0.05
        sy = 0.96 + (i % 2) * 0.14
        p.append(_paint(_capsule(0.052, 0.20, (sx * 0.85, sy, sz), rot=(15, 0, -sx * 65)), SNAKE_GREEN if i % 2 == 0 else (0.12, 0.58, 0.36), rough=0.28))
        p.append(_paint(_sphere(0.062, (sx * 1.15, sy + 0.08, sz + 0.06), (1.1, 0.85, 1.25)), SNAKE_GREEN, rough=0.26))
        p.append(_paint(_sphere(0.018, (sx * 1.18, sy + 0.10, sz + 0.12)), GOLD, emissive=(0.5, 0.4, 0.05)))
    # Pelindung bahu TeamPrimary berlis emas
    for sx in (-1, 1):
        p.append(_team_primary(_sphere(0.11, (sx * 0.27, 0.52, 0), (1.1, 0.78, 1.0))))
        p.append(_paint(_torus(0.10, 0.018, (sx * 0.27, 0.49, 0)), GOLD, metal=0.8, rough=0.18))
    return p


# 3. Athena
def build_athena():
    p = []
    _female_base(p, SKIN, GOLD, cape=True)
    _chibi_face(p)
    # Rambut cokelat bergelombang keluar dari helm
    for sx in (-1, 1):
        p.append(_paint(_sphere(0.13, (sx * 0.27, 0.68, -0.06), (0.9, 1.15, 0.9)), (0.52, 0.36, 0.24), rough=0.45))
    # Helm Korintus emas + jambul besar dominan TeamPrimary!
    p.append(_paint(_sphere(0.35, (0, 0.88, -0.02), (1.05, 0.96, 1.04)), GOLD, metal=0.78, rough=0.18))
    for sx in (-1, 1):
        p.append(_paint(_box((0.08, 0.24, 0.16), (sx * 0.30, 0.73, 0.14), rot=(0, sx * -15, 0)), GOLD, metal=0.8, rough=0.18))
    # Jambul besar helm (TeamPrimary)
    for j in range(5):
        p.append(_team_primary(_sphere(0.135 - j * 0.012, (0, 1.24 + math.sin(j * 0.5) * 0.06, 0.14 - j * 0.11), (0.68, 1.15, 1.0))))
    # Perisai bundar emas dengan emblem TeamGlow di tangan kiri
    p.append(_paint(_cyl(0.20, 0.05, (-0.36, 0.39, 0.14), rot=(0, 0, 90)), GOLD, metal=0.82, rough=0.16))
    p.append(_team_glow(_sphere(0.085, (-0.39, 0.39, 0.14), (0.5, 1.0, 1.0))))
    # Tombak emas di tangan kanan
    p.append(_paint(_cyl(0.022, 0.86, (0.36, 0.56, 0.10), rot=(0, 0, -10)), GOLD, metal=0.8, rough=0.2))
    p.append(_team_glow(_cone(0.058, 0.18, (0.43, 1.02, 0.10), rot=(0, 0, -10), sec=4)))
    return p


# 4. Putri Aurora (Original CupTip / 3D Ludo!)
def build_aurora():
    p = []
    _female_base(p, SKIN, GOLD, cape=True)
    _chibi_face(p, eye_col=(0.45, 0.22, 0.78), glow_eye=(0.18, 0.08, 0.35))
    # Rambut rose-gold bergelombang panjang & mengembang
    p.append(_paint(_sphere(0.35, (0, 0.85, -0.05), (1.12, 1.04, 1.02)), HAIR_ROSE, rough=0.35))
    for sx in (-1, 1):
        p.append(_paint(_sphere(0.16, (sx * 0.31, 0.68, -0.02), (0.95, 1.25, 0.92)), HAIR_ROSE, rough=0.35))
        p.append(_paint(_sphere(0.14, (sx * 0.33, 0.48, -0.06), (1.0, 1.1, 0.85)), HAIR_ROSE, rough=0.35))
    # Jepit Bintang Kristal menyala TeamGlow di sisi rambut!
    p.append(_team_glow(_box((0.14, 0.14, 0.06), (0.24, 1.04, 0.24), rot=(0, -25, 45))))
    p.append(_paint(_box((0.10, 0.10, 0.07), (0.24, 1.04, 0.25), rot=(0, -25, 0)), GOLD, metal=0.8, rough=0.16))
    # Sayap cahaya bintang kecil TeamGlow di punggung
    for sx in (-1, 1):
        p.append(_team_glow(_sphere(0.14, (sx * 0.28, 0.48, -0.22), (1.35, 0.68, 0.28))))
    return p


# 5. Freya
def build_freya():
    p = []
    _female_base(p, SKIN, SILVER, cape=True)
    _chibi_face(p, eye_col=(0.12, 0.46, 0.94))
    # Kepang rambut emas kiri-kanan
    for sx in (-1, 1):
        p.append(_paint(_capsule(0.085, 0.34, (sx * 0.28, 0.62, 0.10), rot=(0, 0, sx * 10)), HAIR_BLONDE, rough=0.40))
        p.append(_paint(_sphere(0.065, (sx * 0.31, 0.42, 0.12)), HAIR_BLONDE, rough=0.40))
    # Kerah bulu putih salju + kalung emas menyala
    p.append(_paint(_torus(0.25, 0.052, (0, 0.54, 0)), WHITE, rough=0.75))
    p.append(_paint(_sphere(0.055, (0, 0.50, 0.25), (1.2, 0.9, 0.5)), GOLD, metal=0.85, rough=0.15, emissive=(0.45, 0.32, 0.04)))
    # Helm Nordik perak dengan kubah TeamPrimary + sayap perak kanan-kiri!
    p.append(_team_primary(_sphere(0.35, (0, 0.87, -0.02), (1.06, 0.94, 1.02))))
    p.append(_paint(_torus(0.34, 0.032, (0, 0.92, 0.01)), SILVER, metal=0.75, rough=0.20))
    for sx in (-1, 1):
        p.append(_paint(_sphere(0.14, (sx * 0.38, 1.04, 0.0), (0.65, 1.45, 0.42), rot=(0, 0, -sx * 24)), SILVER, metal=0.72, rough=0.20))
        p.append(_team_glow(_sphere(0.08, (sx * 0.36, 0.98, 0.03), (0.5, 1.0, 0.4))))
    return p


# 6. Artemis
def build_artemis():
    p = []
    _female_base(p, SKIN, SILVER, cape=True)
    _chibi_face(p, eye_col=(0.14, 0.26, 0.66))
    # Rambut perak mengalir panjang
    p.append(_paint(_sphere(0.35, (0, 0.85, -0.05), (1.12, 1.04, 1.02)), HAIR_SILVER, rough=0.35))
    for sx in (-1, 1):
        p.append(_paint(_sphere(0.15, (sx * 0.30, 0.66, -0.04), (0.95, 1.25, 0.9)), HAIR_SILVER, rough=0.35))
    # Tiara Bulan Sabit Perak + permata TeamGlow
    p.append(_paint(_torus(0.32, 0.022, (0, 0.98, 0.01)), SILVER, metal=0.80, rough=0.18))
    p.append(_paint(_torus(0.11, 0.026, (0, 1.12, 0.29), rot=(90, 0, 0)), SILVER, metal=0.85, rough=0.15))
    p.append(_team_glow(_sphere(0.042, (0, 1.04, 0.32))))
    # Busur Cahaya Bulan (TeamGlow) di tangan kanan!
    p.append(_team_glow(_torus(0.24, 0.024, (0.37, 0.48, 0.14), rot=(90, 0, 0))))
    p.append(_paint(_cyl(0.012, 0.46, (0.37, 0.48, 0.14)), WHITE, emissive=(0.5, 0.7, 0.9)))
    return p


BUILDERS = [
    ("chibi_cleopatra", build_cleopatra),
    ("chibi_medusa",    build_medusa),
    ("chibi_athena",    build_athena),
    ("chibi_aurora",    build_aurora),
    ("chibi_freya",     build_freya),
    ("chibi_artemis",   build_artemis),
]

for cid, fn in BUILDERS:
    sc = trimesh.Scene()
    for i, m in enumerate(fn()):
        sc.add_geometry(m, node_name=f"{cid}_{i}")
    b = sc.bounds
    h = max(1e-4, b[1][1] - b[0][1])
    cx = 0.5 * (b[0][0] + b[1][0])
    cz = 0.5 * (b[0][2] + b[1][2])
    s = 1.35 / h
    for g in sc.geometry.values():
        g.apply_translation([-cx, -b[0][1], -cz])
        g.apply_scale(s)
    out_p = os.path.join(OUT_DIR, f"{cid}.glb")
    sc.export(out_p)
    raw = open(out_p, "rb").read()
    assert raw[:4] == b"glTF"
    nb = sc.bounds
    print(f"OK {cid:18s} | {len(raw):7d} bytes | H={nb[1][1]-nb[0][1]:.3f} Ymin={nb[0][1]:.3f} | sha256={hashlib.sha256(raw).hexdigest()}")
