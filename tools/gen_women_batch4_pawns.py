#!/usr/bin/env python3
"""
Generator Batch 4 (6 Karakter Wanita Fantasi, Elemen & Kasual Imut .glb) langsung ke CORE:
  chibi_putri_sakura, chibi_ratu_es, chibi_peri_hutan,
  chibi_barista_kopi, chibi_bajak_putri, chibi_penyihir_bulan
- Material PBR normal estetik (TANPA emission glow).
- Slot material eksplisit: TeamPrimary, TeamAccent, TeamGlow agar kostum dominan otomatis
  mengikuti warna base tim (Biru/Merah/Kuning/Hijau).
- Normalisasi otomatis H = 1.350, Ymin = 0.000.
"""
import math, os
import trimesh
from trimesh.transformations import rotation_matrix

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "pawns")
os.makedirs(OUT_DIR, exist_ok=True)

SKIN = (0.98, 0.83, 0.72)
BLUSH = (0.96, 0.56, 0.58)
WHITE = (0.97, 0.98, 1.0)
CREAM = (0.97, 0.93, 0.82)
GOLD = (0.95, 0.78, 0.28)
SILVER = (0.86, 0.89, 0.94)
COFFEE = (0.42, 0.24, 0.14)
LATTE = (0.76, 0.56, 0.38)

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

def _tp(m): return _paint(m, (0.18, 0.54, 0.94), metal=0.08, rough=0.40, name="TeamPrimary")
def _ta(m): return _paint(m, (0.11, 0.34, 0.72), metal=0.14, rough=0.36, name="TeamAccent")
def _tg(m): return _paint(m, (0.36, 0.84, 0.98), metal=0.24, rough=0.22, name="TeamGlow")
def _gold(m): return _paint(m, GOLD, metal=0.78, rough=0.24)
def _silver(m): return _paint(m, SILVER, metal=0.72, rough=0.26)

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

def _base_chibi(parts, hair_col, dress_style="skirt", eye_col=(0.14, 0.14, 0.22)):
    parts.append(_ta(_cyl(0.36, 0.08, (0, 0.04, 0))))
    parts.append(_gold(_torus(0.355, 0.022, (0, 0.08, 0))))
    for sx in (-0.11, 0.11):
        parts.append(_ta(_sphere(0.085, (sx, 0.12, 0.04), (0.95, 0.72, 1.25), sub=2)))
    if dress_style == "skirt":
        parts.append(_tp(_cone(0.33, 0.56, (0, 0.13, 0), sec=26)))
        parts.append(_gold(_torus(0.28, 0.020, (0, 0.22, 0))))
        parts.append(_tp(_cyl(0.18, 0.24, (0, 0.50, 0), sec=22)))
        parts.append(_ta(_torus(0.18, 0.028, (0, 0.42, 0))))
    else:
        parts.append(_tp(_cyl(0.21, 0.34, (0, 0.30, 0), sec=22)))
        parts.append(_tp(_sphere(0.22, (0, 0.48, 0), (1.05, 1.0, 0.92), sub=3)))
        parts.append(_ta(_torus(0.21, 0.026, (0, 0.35, 0))))
        parts.append(_ta(_cyl(0.17, 0.10, (0, 0.15, 0), sec=20)))
    for sx in (-1, 1):
        parts.append(_tp(_sphere(0.09, (sx*0.25, 0.50, 0.03), (0.85, 1.15, 0.85), rot=(0, 0, sx*22), sub=2)))
        parts.append(_paint(_sphere(0.062, (sx*0.29, 0.39, 0.07), sub=2), SKIN, metal=0.02, rough=0.48))
    parts.append(_paint(_sphere(0.30, (0, 0.90, 0), (1.03, 0.97, 0.98), sub=3), SKIN, metal=0.02, rough=0.46))
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.058, (sx*0.11, 0.91, 0.265), (0.95, 1.12, 0.60), sub=2), eye_col, metal=0.08, rough=0.22))
        parts.append(_paint(_sphere(0.020, (sx*0.095, 0.935, 0.295), sub=1), WHITE, metal=0.0, rough=0.20))
        parts.append(_paint(_sphere(0.042, (sx*0.18, 0.84, 0.245), (1.2, 0.65, 0.45), sub=1), BLUSH, metal=0.0, rough=0.55))
    parts.append(_paint(_sphere(0.318, (0, 0.94, -0.025), (1.04, 0.99, 1.02), sub=3), hair_col, metal=0.06, rough=0.38))
    for bx in (-0.14, 0.0, 0.14):
        parts.append(_paint(_cone(0.09, 0.18, (bx, 1.06, 0.22), rot=(155, 0, -bx*120), sec=14), hair_col, metal=0.06, rough=0.38))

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

def build_putri_sakura():
    parts = []
    hair = (0.86, 0.48, 0.56)
    _base_chibi(parts, hair, dress_style="skirt", eye_col=(0.46, 0.12, 0.26))
    # Twin hair loops kiri-kanan + jepit bunga sakura emas
    for sx in (-1, 1):
        parts.append(_paint(_torus(0.14, 0.055, (sx*0.28, 1.15, -0.02), rot=(90, 0, sx*24)), hair, 0.06, 0.38))
        parts.append(_gold(_sphere(0.062, (sx*0.22, 1.12, 0.08), (1.1, 1.1, 0.55), sub=2)))
    # Obi pita emas besar di punggung
    parts.append(_gold(_box((0.28, 0.18, 0.10), (0, 0.42, -0.22))))
    parts.append(_gold(_torus(0.19, 0.032, (0, 0.42, 0.0))))
    _export(parts, "chibi_putri_sakura")

def build_ratu_es():
    parts = []
    hair = (0.62, 0.92, 0.88)
    _base_chibi(parts, hair, dress_style="coat", eye_col=(0.18, 0.46, 0.68))
    # Rambut bob mint melengkung di samping
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.13, (sx*0.27, 0.80, -0.01), (0.82, 1.22, 0.92), sub=3), hair, 0.06, 0.36))
    # Topi baret musim dingin dominan TeamPrimary + pin bintang perak & permata kristal
    parts.append(_tp(_sphere(0.34, (0, 1.15, -0.02), (1.06, 0.48, 1.04), rot=(-6, 0, 0), sub=3)))
    parts.append(_ta(_torus(0.32, 0.032, (0, 1.08, -0.01), rot=(-6, 0, 0))))
    parts.append(_silver(_sphere(0.055, (0.16, 1.14, 0.29), (1.1, 1.1, 0.5), sub=2)))
    parts.append(_tg(_sphere(0.032, (0.24, 1.12, 0.27), sub=2)))
    # Kerah bulu salju putih tebal
    for a in range(8):
        ang = math.radians(a * 45)
        parts.append(_paint(_sphere(0.072, (math.sin(ang)*0.19, 0.61, math.cos(ang)*0.19), sub=2), WHITE, 0.02, 0.55))
    # Kancing emas di mantel
    for ky in (0.50, 0.40, 0.30):
        parts.append(_gold(_sphere(0.024, (0, ky, 0.22), sub=1)))
    _export(parts, "chibi_ratu_es")

def build_peri_hutan():
    parts = []
    hair = (0.78, 0.56, 0.30)
    _base_chibi(parts, hair, dress_style="skirt", eye_col=(0.30, 0.36, 0.12))
    # Rambut bergelombang kiri-kanan
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.14, (sx*0.30, 0.78, -0.04), (0.80, 1.42, 0.88), sub=3), hair, 0.06, 0.38))
    # Mahkota rangkaian daun & bunga di kepala
    parts.append(_tp(_torus(0.30, 0.034, (0, 1.09, 0.0), rot=(-10, 0, 0))))
    for a in (-60, -25, 10, 45, 75):
        ang = math.radians(a)
        parts.append(_gold(_sphere(0.038, (math.sin(ang)*0.31, 1.11, math.cos(ang)*0.31), sub=2)))
    # Sayap kupu-kupu glossy di punggung (TeamGlow + TeamPrimary)
    for sx in (-1, 1):
        parts.append(_tg(_sphere(0.22, (sx*0.34, 0.64, -0.22), (1.15, 0.82, 0.16), rot=(10, -sx*22, sx*24), sub=3)))
        parts.append(_tp(_sphere(0.15, (sx*0.26, 0.44, -0.22), (0.95, 0.75, 0.16), rot=(10, -sx*18, -sx*16), sub=2)))
    _export(parts, "chibi_peri_hutan")

def build_barista_kopi():
    parts = []
    hair = (0.28, 0.16, 0.10)
    _base_chibi(parts, hair, dress_style="skirt", eye_col=(0.24, 0.14, 0.08))
    # Konde rendah di belakang kepala
    parts.append(_paint(_sphere(0.14, (0.14, 0.74, -0.26), sub=3), hair, 0.06, 0.38))
    # Topi barista (cap) dominan TeamPrimary + visor depan
    parts.append(_tp(_sphere(0.33, (0, 1.06, -0.01), (1.03, 0.72, 1.03), sub=3)))
    parts.append(_ta(_cyl(0.26, 0.032, (0, 1.04, 0.18), rot=(12, 0, 0), sec=20)))
    # Kerah kemeja krem di atas celemek
    parts.append(_paint(_torus(0.185, 0.034, (0, 0.60, 0.01)), CREAM, 0.02, 0.48))
    # Pin biji kopi emas di dada kiri
    parts.append(_gold(_sphere(0.042, (0.10, 0.48, 0.21), (0.85, 1.15, 0.55), sub=2)))
    # Gelas es kopi dengan dome lid & sedotan di tangan kanan!
    parts.append(_paint(_cyl(0.065, 0.14, (-0.23, 0.44, 0.22), sec=18), COFFEE, 0.08, 0.30))
    parts.append(_paint(_cyl(0.068, 0.05, (-0.23, 0.49, 0.22), sec=18), LATTE, 0.06, 0.32))
    parts.append(_paint(_sphere(0.070, (-0.23, 0.52, 0.22), (1.0, 0.85, 1.0), sub=2), WHITE, 0.16, 0.18))
    parts.append(_gold(_cyl(0.014, 0.12, (-0.23, 0.60, 0.22), rot=(0, 0, 12), sec=10)))
    _export(parts, "chibi_barista_kopi")

def build_bajak_putri():
    parts = []
    hair = (0.58, 0.22, 0.12)
    _base_chibi(parts, hair, dress_style="coat", eye_col=(0.24, 0.14, 0.08))
    # Rambut bergelombang sebahu
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.13, (sx*0.28, 0.78, -0.03), (0.80, 1.28, 0.90), sub=3), hair, 0.06, 0.38))
    # Topi kapten tricorn dominan TeamPrimary + list emas + bulu putih
    parts.append(_tp(_cyl(0.28, 0.18, (0, 1.18, -0.02), sec=22)))
    parts.append(_ta(_cyl(0.43, 0.045, (0, 1.12, -0.01), rot=(-8, 0, 0), sec=3)))
    parts.append(_gold(_torus(0.32, 0.025, (0, 1.15, -0.01), rot=(-8, 0, 0))))
    parts.append(_paint(_sphere(0.14, (0.28, 1.30, -0.06), (1.25, 0.85, 0.55), rot=(0, 0, -28), sub=2), WHITE, 0.04, 0.46))
    # Epaulette emas di bahu + kompas emas di dada
    for sx in (-1, 1):
        parts.append(_gold(_box((0.12, 0.04, 0.08), (sx*0.24, 0.60, 0.0))))
    parts.append(_gold(_cyl(0.055, 0.025, (0.11, 0.46, 0.22), rot=(90, 0, 0), sec=16)))
    parts.append(_tg(_cyl(0.036, 0.028, (0.11, 0.46, 0.225), rot=(90, 0, 0), sec=14)))
    _export(parts, "chibi_bajak_putri")

def build_penyihir_bulan():
    parts = []
    hair = (0.16, 0.14, 0.38)
    _base_chibi(parts, hair, dress_style="skirt", eye_col=(0.30, 0.14, 0.52))
    # Rambut bergelombang panjang malam
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.15, (sx*0.30, 0.78, -0.04), (0.82, 1.48, 0.90), sub=3), hair, 0.06, 0.38))
    # Bando emas + bulan sabit besar & bintang di puncak dahi
    parts.append(_gold(_torus(0.315, 0.024, (0, 1.05, 0.0), rot=(-12, 0, 0))))
    parts.append(_gold(_torus(0.11, 0.030, (0, 1.24, 0.22), rot=(90, 0, 0))))
    parts.append(_tg(_sphere(0.055, (0.04, 1.26, 0.23), (1.1, 1.1, 0.6), sub=2)))
    # Jubah bahu bertabur bintang emas
    parts.append(_tp(_cone(0.31, 0.24, (0, 0.50, 0.0), sec=24)))
    parts.append(_gold(_torus(0.28, 0.022, (0, 0.50, 0.0))))
    parts.append(_gold(_sphere(0.048, (0, 0.58, 0.21), (1.1, 1.1, 0.5), sub=2)))
    _export(parts, "chibi_penyihir_bulan")

if __name__ == "__main__":
    build_putri_sakura()
    build_ratu_es()
    build_peri_hutan()
    build_barista_kopi()
    build_bajak_putri()
    build_penyihir_bulan()
    print("Batch 4 CORE complete!")
