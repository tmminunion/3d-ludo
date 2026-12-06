#!/usr/bin/env python3
"""
Generator Batch 3 (6 Karakter Wanita Cyber, Pop Star & Esports Girl .glb) langsung ke CORE:
  chibi_idola_bintang, chibi_cyber_witch, chibi_gamer_girl,
  chibi_astronot_luna, chibi_dj_aurora, chibi_mecha_nova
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
EYE_DARK = (0.09, 0.08, 0.12)
WHITE = (0.97, 0.98, 1.0)
GOLD = (0.95, 0.78, 0.28)
SILVER = (0.86, 0.89, 0.94)
DARK_METAL = (0.18, 0.20, 0.26)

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
    # Pedestal & sepatu
    parts.append(_ta(_cyl(0.36, 0.08, (0, 0.04, 0))))
    parts.append(_gold(_torus(0.355, 0.022, (0, 0.08, 0))))
    for sx in (-0.11, 0.11):
        parts.append(_ta(_sphere(0.085, (sx, 0.12, 0.04), (0.95, 0.72, 1.25), sub=2)))
    # Badan / gaun / jaket dominan TeamPrimary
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
    # Lengan chibi
    for sx in (-1, 1):
        parts.append(_tp(_sphere(0.09, (sx*0.25, 0.50, 0.03), (0.85, 1.15, 0.85), rot=(0, 0, sx*22), sub=2)))
        parts.append(_paint(_sphere(0.062, (sx*0.29, 0.39, 0.07), sub=2), SKIN, metal=0.02, rough=0.48))
    # Kepala & wajah manis
    parts.append(_paint(_sphere(0.30, (0, 0.90, 0), (1.03, 0.97, 0.98), sub=3), SKIN, metal=0.02, rough=0.46))
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.058, (sx*0.11, 0.91, 0.265), (0.95, 1.12, 0.60), sub=2), eye_col, metal=0.08, rough=0.22))
        parts.append(_paint(_sphere(0.020, (sx*0.095, 0.935, 0.295), sub=1), WHITE, metal=0.0, rough=0.20))
        parts.append(_paint(_sphere(0.042, (sx*0.18, 0.84, 0.245), (1.2, 0.65, 0.45), sub=1), BLUSH, metal=0.0, rough=0.55))
    # Rambut dasar (topi rambut + poni)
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

def build_idola_bintang():
    parts = []
    hair = (0.20, 0.18, 0.48)
    _base_chibi(parts, hair, dress_style="skirt", eye_col=(0.24, 0.18, 0.56))
    # Twin-tail rambut panjang kiri & kanan + jepit bintang emas
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.15, (sx*0.36, 0.92, -0.04), (0.82, 1.35, 0.85), rot=(0, 0, -sx*16), sub=3), hair, 0.06, 0.38))
        parts.append(_paint(_cone(0.11, 0.34, (sx*0.42, 0.56, -0.05), rot=(180, 0, -sx*10), sec=18), hair, 0.06, 0.38))
        parts.append(_gold(_sphere(0.065, (sx*0.28, 1.08, 0.08), (1.1, 1.1, 0.55), sub=2)))
    # Topi mini panggung miring di kanan atas
    parts.append(_tp(_cyl(0.10, 0.11, (0.14, 1.24, 0.04), rot=(0, 0, -18), sec=18)))
    parts.append(_gold(_torus(0.11, 0.018, (0.13, 1.19, 0.04), rot=(0, 0, -18))))
    # Mikrofon panggung di tangan kanan
    parts.append(_ta(_cyl(0.025, 0.16, (0.18, 0.54, 0.22), rot=(25, 0, 22), sec=14)))
    parts.append(_tg(_sphere(0.058, (0.13, 0.64, 0.25), sub=2)))
    parts.append(_gold(_torus(0.056, 0.012, (0.13, 0.64, 0.25), rot=(25, 0, 22))))
    _export(parts, "chibi_idola_bintang")

def build_cyber_witch():
    parts = []
    hair = (0.64, 0.50, 0.92)
    _base_chibi(parts, hair, dress_style="coat", eye_col=(0.24, 0.16, 0.42))
    # Rambut bob samping melengkung
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.13, (sx*0.28, 0.80, -0.02), (0.78, 1.28, 0.92), sub=3), hair, 0.06, 0.38))
    # Topi penyihir cyber berujung runcing + pita emas + permata TeamGlow
    parts.append(_ta(_cyl(0.42, 0.036, (0, 1.14, -0.01), rot=(-6, 0, 0), sec=28)))
    parts.append(_tp(_cone(0.25, 0.44, (0, 1.15, -0.02), rot=(-10, 0, 8), sec=24)))
    parts.append(_gold(_torus(0.245, 0.028, (0, 1.18, -0.01), rot=(-6, 0, 0))))
    parts.append(_tg(_sphere(0.068, (0, 1.21, 0.24), (0.82, 1.12, 0.55), sub=2)))
    # Kerah tinggi cyber + drone mungil melayang di sisi kiri
    parts.append(_silver(_torus(0.18, 0.028, (0, 0.62, 0))))
    parts.append(_silver(_sphere(0.075, (-0.39, 0.66, 0.06), sub=2)))
    parts.append(_tg(_sphere(0.035, (-0.39, 0.66, 0.13), sub=2)))
    _export(parts, "chibi_cyber_witch")

def build_gamer_girl():
    parts = []
    hair = (0.44, 0.22, 0.14)
    _base_chibi(parts, hair, dress_style="coat", eye_col=(0.18, 0.12, 0.10))
    # Side ponytail kanan
    parts.append(_paint(_sphere(0.15, (-0.35, 0.84, -0.08), (0.85, 1.45, 0.85), rot=(0, 0, 18), sub=3), hair, 0.06, 0.38))
    parts.append(_paint(_cone(0.11, 0.30, (-0.42, 0.52, -0.10), rot=(180, 0, 14), sec=18), hair, 0.06, 0.38))
    # Headset gaming + telinga kucing dominan TeamPrimary & TeamGlow
    parts.append(_tp(_torus(0.32, 0.036, (0, 0.94, 0.0), rot=(0, 90, 90))))
    for sx in (-1, 1):
        parts.append(_tp(_cyl(0.095, 0.075, (sx*0.33, 0.90, 0.0), rot=(0, 0, 90), sec=20)))
        parts.append(_tg(_cyl(0.062, 0.082, (sx*0.34, 0.90, 0.0), rot=(0, 0, 90), sec=18)))
        # Telinga kucing di atas bando
        parts.append(_tp(_cone(0.095, 0.18, (sx*0.18, 1.19, 0.02), rot=(0, 0, -sx*18), sec=16)))
        parts.append(_tg(_cone(0.055, 0.11, (sx*0.18, 1.20, 0.055), rot=(0, 0, -sx*18), sec=14)))
    # Kerah hoodie putih
    parts.append(_paint(_torus(0.19, 0.036, (0, 0.62, 0.02)), WHITE, 0.04, 0.44))
    _export(parts, "chibi_gamer_girl")

def build_astronot_luna():
    parts = []
    hair = (0.14, 0.18, 0.44)
    _base_chibi(parts, hair, dress_style="coat", eye_col=(0.16, 0.16, 0.48))
    # Helm astronot bulat putih terbuka di depan + ring emas
    parts.append(_paint(_sphere(0.365, (0, 0.92, -0.04), (1.04, 1.02, 0.95), sub=3), WHITE, 0.08, 0.30))
    parts.append(_gold(_torus(0.305, 0.030, (0, 0.91, 0.18), rot=(90, 0, 0))))
    parts.append(_gold(_torus(0.22, 0.030, (0, 0.62, 0.0))))
    # Ear pod samping helm
    for sx in (-1, 1):
        parts.append(_tp(_cyl(0.085, 0.06, (sx*0.38, 0.92, -0.02), rot=(0, 0, 90), sec=18)))
    # Lencana bulan sabit emas di dada & rambut
    parts.append(_tg(_box((0.16, 0.14, 0.06), (0, 0.47, 0.21))))
    parts.append(_gold(_torus(0.045, 0.015, (0, 0.47, 0.245), rot=(90, 0, 0))))
    # Jetpack mini di punggung
    parts.append(_tp(_box((0.30, 0.34, 0.16), (0, 0.46, -0.22))))
    for sx in (-0.09, 0.09):
        parts.append(_silver(_cyl(0.055, 0.14, (sx, 0.30, -0.25), sec=16)))
    _export(parts, "chibi_astronot_luna")

def build_dj_aurora():
    parts = []
    hair = (0.86, 0.26, 0.48)
    _base_chibi(parts, hair, dress_style="coat", eye_col=(0.24, 0.10, 0.20))
    # Rambut bob berlapis
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.13, (sx*0.27, 0.80, -0.01), (0.76, 1.25, 0.92), sub=3), hair, 0.06, 0.38))
    # Headphone studio besar
    parts.append(_ta(_torus(0.33, 0.040, (0, 0.95, 0.0), rot=(0, 90, 90))))
    for sx in (-1, 1):
        parts.append(_paint(_cyl(0.115, 0.08, (sx*0.34, 0.90, 0.0), rot=(0, 0, 90), sec=22), DARK_METAL, 0.22, 0.34))
        parts.append(_tp(_cyl(0.09, 0.09, (sx*0.355, 0.90, 0.0), rot=(0, 0, 90), sec=20)))
        parts.append(_gold(_torus(0.095, 0.015, (sx*0.35, 0.90, 0.0), rot=(0, 0, 90))))
    # Kacamata visor futuristik naik di dahi
    parts.append(_tg(_box((0.34, 0.10, 0.05), (0, 1.08, 0.25), rot=(-12, 0, 0))))
    parts.append(_paint(_box((0.36, 0.025, 0.06), (0, 1.13, 0.24), rot=(-12, 0, 0)), DARK_METAL, 0.30, 0.30))
    # Kerah jaket bomber + aksen ritsleting emas
    parts.append(_paint(_torus(0.19, 0.036, (0, 0.62, 0.0)), DARK_METAL, 0.12, 0.44))
    parts.append(_gold(_box((0.035, 0.32, 0.05), (0, 0.44, 0.20))))
    _export(parts, "chibi_dj_aurora")

def build_mecha_nova():
    parts = []
    hair = (0.88, 0.90, 0.95)
    _base_chibi(parts, hair, dress_style="coat", eye_col=(0.18, 0.22, 0.28))
    # Twin buns perak di atas kepala + cincin emas
    for sx in (-1, 1):
        parts.append(_paint(_sphere(0.135, (sx*0.23, 1.17, -0.02), sub=3), hair, 0.12, 0.34))
        parts.append(_gold(_torus(0.11, 0.020, (sx*0.20, 1.11, -0.02), rot=(0, 0, -sx*32))))
    # Bando mecha + sirip antena aerodinamis kiri kanan
    parts.append(_silver(_torus(0.32, 0.028, (0, 0.94, 0.0), rot=(0, 90, 90))))
    for sx in (-1, 1):
        parts.append(_silver(_box((0.06, 0.32, 0.09), (sx*0.38, 1.02, 0.0), rot=(0, 0, -sx*22))))
        parts.append(_gold(_box((0.045, 0.10, 0.07), (sx*0.44, 1.15, 0.0), rot=(0, 0, -sx*22))))
        parts.append(_tg(_cyl(0.065, 0.07, (sx*0.33, 0.90, 0.0), rot=(0, 0, 90), sec=18)))
        # Pelindung bahu mecha (pauldrons)
        parts.append(_tp(_sphere(0.125, (sx*0.26, 0.56, 0.0), (1.1, 0.85, 1.05), sub=2)))
        parts.append(_silver(_torus(0.10, 0.018, (sx*0.26, 0.52, 0.0))))
    # Pelindung dada mecha + inti kristal glossy
    parts.append(_silver(_box((0.26, 0.16, 0.08), (0, 0.48, 0.18))))
    parts.append(_tg(_sphere(0.055, (0, 0.48, 0.225), (1.0, 1.0, 0.55), sub=2)))
    _export(parts, "chibi_mecha_nova")

if __name__ == "__main__":
    build_idola_bintang()
    build_cyber_witch()
    build_gamer_girl()
    build_astronot_luna()
    build_dj_aurora()
    build_mecha_nova()
    print("Batch 3 CORE complete!")
