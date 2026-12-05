#!/usr/bin/env python3
"""
Generator 11 karakter Chibi 3D (.glb) terinspirasi poster resmi 3D Ludo (191901.png).
- Semua silinder/kerucut/torus diputar ke sumbu-Y (upright) — bebas bug roda vertikal!
- Normalisasi otomatis ke tinggi tepat H = 1.35 dan Ymin = 0.000.
"""
import math
import os
import numpy as np
import trimesh
from trimesh.transformations import rotation_matrix

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "pawns")
os.makedirs(OUT_DIR, exist_ok=True)


def _mat(rgba, metal=0.12, rough=0.38, emissive=None):
    c = [int(v * 255) if v <= 1.0 else int(v) for v in rgba]
    if len(c) == 3:
        c.append(255)
    kwargs = dict(
        baseColorFactor=[c[0] / 255.0, c[1] / 255.0, c[2] / 255.0, c[3] / 255.0],
        metallicFactor=float(metal),
        roughnessFactor=float(rough),
    )
    if emissive is not None:
        kwargs["emissiveFactor"] = [float(x) for x in emissive]
    return trimesh.visual.material.PBRMaterial(**kwargs)


def _paint(m, rgba, metal=0.12, rough=0.38, emissive=None):
    m = m.copy()
    m.visual = trimesh.visual.TextureVisuals(material=_mat(rgba, metal, rough, emissive))
    return m


def _sphere(r, pos=(0, 0, 0), scale=(1, 1, 1), sub=3):
    m = trimesh.creation.icosphere(subdivisions=sub, radius=r)
    if scale != (1, 1, 1):
        m.apply_scale(scale)
    m.apply_translation(pos)
    return m


def _cyl(r, h, pos=(0, 0, 0), rot=(0, 0, 0), sec=24):
    m = trimesh.creation.cylinder(radius=r, height=h, sections=sec)
    # trimesh cylinder defaults along Z; rotate 90 deg around X -> upright along Y
    m.apply_transform(rotation_matrix(math.radians(90), [1, 0, 0]))
    if rot[0]:
        m.apply_transform(rotation_matrix(math.radians(rot[0]), [1, 0, 0]))
    if rot[1]:
        m.apply_transform(rotation_matrix(math.radians(rot[1]), [0, 1, 0]))
    if rot[2]:
        m.apply_transform(rotation_matrix(math.radians(rot[2]), [0, 0, 1]))
    m.apply_translation(pos)
    return m


def _cone(r, h, pos=(0, 0, 0), rot=(0, 0, 0), sec=20):
    m = trimesh.creation.cone(radius=r, height=h, sections=sec)
    # cone defaults along +Z; rotate -90 around X -> tip points +Y
    m.apply_transform(rotation_matrix(math.radians(-90), [1, 0, 0]))
    if rot[0]:
        m.apply_transform(rotation_matrix(math.radians(rot[0]), [1, 0, 0]))
    if rot[1]:
        m.apply_transform(rotation_matrix(math.radians(rot[1]), [0, 1, 0]))
    if rot[2]:
        m.apply_transform(rotation_matrix(math.radians(rot[2]), [0, 0, 1]))
    m.apply_translation(pos)
    return m


def _box(ext, pos=(0, 0, 0), rot=(0, 0, 0)):
    m = trimesh.creation.box(extents=ext)
    if rot[0]:
        m.apply_transform(rotation_matrix(math.radians(rot[0]), [1, 0, 0]))
    if rot[1]:
        m.apply_transform(rotation_matrix(math.radians(rot[1]), [0, 1, 0]))
    if rot[2]:
        m.apply_transform(rotation_matrix(math.radians(rot[2]), [0, 0, 1]))
    m.apply_translation(pos)
    return m


def _torus(major_r, minor_r, pos=(0, 0, 0), rot=(0, 0, 0), sec=28):
    m = trimesh.creation.torus(major_radius=major_r, minor_radius=minor_r, major_sections=sec, minor_sections=14)
    # torus lies in XY plane; rotate 90 around X -> flat in XZ plane (horizontal halo/ring)
    m.apply_transform(rotation_matrix(math.radians(90), [1, 0, 0]))
    if rot[0]:
        m.apply_transform(rotation_matrix(math.radians(rot[0]), [1, 0, 0]))
    if rot[1]:
        m.apply_transform(rotation_matrix(math.radians(rot[1]), [0, 1, 0]))
    if rot[2]:
        m.apply_transform(rotation_matrix(math.radians(rot[2]), [0, 0, 1]))
    m.apply_translation(pos)
    return m


def _capsule(r, h, pos=(0, 0, 0), rot=(0, 0, 0), sec=16):
    m = trimesh.creation.capsule(height=h, radius=r, count=[sec, sec])
    m.apply_transform(rotation_matrix(math.radians(90), [1, 0, 0]))
    if rot[0]:
        m.apply_transform(rotation_matrix(math.radians(rot[0]), [1, 0, 0]))
    if rot[1]:
        m.apply_transform(rotation_matrix(math.radians(rot[1]), [0, 1, 0]))
    if rot[2]:
        m.apply_transform(rotation_matrix(math.radians(rot[2]), [0, 0, 1]))
    m.apply_translation(pos)
    return m


# Shared palette
SKIN = (0.99, 0.84, 0.72)
CHEEK = (0.98, 0.54, 0.56)
EYE_DARK = (0.07, 0.09, 0.14)
WHITE = (0.97, 0.98, 1.0)
GOLD = (0.98, 0.78, 0.16)
BLUE = (0.14, 0.52, 0.96)
NAVY = (0.10, 0.20, 0.44)
CYAN = (0.16, 0.92, 1.0)
PINK = (0.96, 0.22, 0.76)
RED = (0.94, 0.22, 0.28)
ORANGE = (0.98, 0.54, 0.14)
GREEN = (0.20, 0.84, 0.42)
BROWN = (0.40, 0.23, 0.12)
DARK_BASE = (0.14, 0.19, 0.30)


def _base_chibi(parts, body_col, trim_col=GOLD, skin_col=SKIN, wave_right=False, head_sub=3):
    # Flat pedestal base
    parts.append(_paint(_cyl(0.36, 0.06, (0, 0.03, 0)), DARK_BASE, metal=0.25, rough=0.35))
    parts.append(_paint(_torus(0.36, 0.022, (0, 0.055, 0)), trim_col, metal=0.6, rough=0.25))
    # Cute stubby feet/boots
    parts.append(_paint(_sphere(0.11, (-0.12, 0.12, 0.03), (1.0, 0.75, 1.25)), NAVY, metal=0.1, rough=0.4))
    parts.append(_paint(_sphere(0.11, (0.12, 0.12, 0.03), (1.0, 0.75, 1.25)), NAVY, metal=0.1, rough=0.4))
    # Plump rounded chibi torso
    parts.append(_paint(_sphere(0.27, (0, 0.38, 0), (1.0, 1.08, 0.95)), body_col, metal=0.12, rough=0.35))
    # Belt / trim ring
    parts.append(_paint(_torus(0.255, 0.032, (0, 0.28, 0)), trim_col, metal=0.55, rough=0.25))
    # Cute stubby arms
    if wave_right:
        parts.append(_paint(_capsule(0.075, 0.14, (-0.31, 0.42, 0.04), rot=(0, 0, 32)), body_col))
        parts.append(_paint(_capsule(0.075, 0.15, (0.31, 0.54, 0.06), rot=(-18, 0, -48)), body_col))
        parts.append(_paint(_sphere(0.072, (0.39, 0.63, 0.09)), skin_col))
    else:
        parts.append(_paint(_capsule(0.075, 0.14, (-0.31, 0.42, 0.04), rot=(0, 0, 30)), body_col))
        parts.append(_paint(_capsule(0.075, 0.14, (0.31, 0.42, 0.04), rot=(0, 0, -30)), body_col))
    # Big adorable chibi head
    parts.append(_paint(_sphere(0.32, (0, 0.80, 0), (1.06, 0.98, 1.0), sub=head_sub), skin_col, metal=0.04, rough=0.45))


def _cute_eyes(parts, y=0.80, z=0.30, dx=0.11, cheek=True):
    for sx in (-1, 1):
        # Vertical pill glossy black eye
        parts.append(_paint(_sphere(0.052, (sx * dx, y, z), (0.82, 1.22, 0.55)), EYE_DARK, metal=0.2, rough=0.08))
        # White sparkle catchlight
        parts.append(_paint(_sphere(0.018, (sx * dx + 0.015, y + 0.025, z + 0.024)), WHITE, emissive=(0.4, 0.4, 0.4)))
        if cheek:
            parts.append(_paint(_sphere(0.036, (sx * (dx + 0.075), y - 0.06, z - 0.015), (1.15, 0.72, 0.45)), CHEEK, rough=0.6))


def _headphones(parts, cup_col, band_col=NAVY, y=0.81, r=0.35):
    # Top headband arc
    parts.append(_paint(_torus(r, 0.032, (0, y + 0.02, 0), rot=(90, 0, 0)), band_col, metal=0.3, rough=0.3))
    for sx in (-1, 1):
        parts.append(_paint(_cyl(0.105, 0.075, (sx * (r + 0.01), y, 0.01), rot=(0, 0, 90)), cup_col, metal=0.35, rough=0.25))
        parts.append(_paint(_torus(0.085, 0.018, (sx * (r + 0.04), y, 0.01), rot=(0, 0, 90)), CYAN, metal=0.2, rough=0.2, emissive=(0.1, 0.55, 0.75)))


# 1. Pangeran Mahkota
def build_chibi_pangeran():
    p = []
    _base_chibi(p, BLUE, GOLD, SKIN, wave_right=True)
    _cute_eyes(p, y=0.80, z=0.30, dx=0.105)
    # Collar gold ring
    p.append(_paint(_torus(0.22, 0.028, (0, 0.54, 0)), GOLD, metal=0.65, rough=0.22))
    # Royal 5-point gold crown with cyan gems
    p.append(_paint(_cyl(0.26, 0.11, (0, 1.07, 0)), GOLD, metal=0.72, rough=0.20))
    for i in range(6):
        ang = i * math.pi / 3.0
        px, pz = math.sin(ang) * 0.23, math.cos(ang) * 0.23
        p.append(_paint(_cone(0.068, 0.16, (px, 1.18, pz)), GOLD, metal=0.75, rough=0.18))
        p.append(_paint(_sphere(0.032, (px, 1.26, pz)), GOLD, metal=0.8, rough=0.15))
    # Front cyan jewel on crown
    p.append(_paint(_sphere(0.052, (0, 1.09, 0.265), (1.0, 1.1, 0.6)), CYAN, metal=0.2, rough=0.1, emissive=(0.15, 0.7, 0.9)))
    return p


# 2. Robot Mecha Biru
def build_chibi_robot():
    p = []
    _base_chibi(p, WHITE, BLUE, WHITE, wave_right=False)
    # Blue chest core plate + glowing cyan LED
    p.append(_paint(_box((0.22, 0.18, 0.10), (0, 0.39, 0.23)), BLUE, metal=0.35, rough=0.25))
    p.append(_paint(_box((0.12, 0.10, 0.04), (0, 0.39, 0.28)), CYAN, emissive=(0.2, 0.85, 1.0)))
    # Dark recessed visor face screen
    p.append(_paint(_sphere(0.28, (0, 0.80, 0.08), (1.02, 0.78, 0.88)), EYE_DARK, metal=0.45, rough=0.08))
    # Glowing cyan pill LED eyes
    for sx in (-1, 1):
        p.append(_paint(_capsule(0.038, 0.075, (sx * 0.105, 0.81, 0.325)), CYAN, emissive=(0.2, 0.9, 1.0)))
    # Side white-cyan ear pods
    _headphones(p, WHITE, BLUE, y=0.80, r=0.34)
    # Twin antennas + top cyan beacon
    for sx in (-1, 1):
        p.append(_paint(_cyl(0.018, 0.22, (sx * 0.21, 1.14, 0), rot=(0, 0, -sx * 20)), BLUE, metal=0.5, rough=0.25))
        p.append(_paint(_sphere(0.045, (sx * 0.25, 1.25, 0)), CYAN, emissive=(0.15, 0.75, 0.95)))
    p.append(_paint(_sphere(0.075, (0, 1.13, 0), (1.1, 0.8, 1.1)), CYAN, emissive=(0.15, 0.7, 0.9)))
    return p


# 3. Astronot Langit
def build_chibi_astronot():
    p = []
    _base_chibi(p, WHITE, BLUE, SKIN, wave_right=False)
    _cute_eyes(p, y=0.79, z=0.28, dx=0.10)
    # Blonde bangs inside helmet
    for bx, by in [(-0.12, 0.96), (0, 0.98), (0.12, 0.96), (-0.20, 0.88), (0.20, 0.88)]:
        p.append(_paint(_sphere(0.085, (bx, by, 0.16), (1.1, 0.9, 0.8)), (0.98, 0.82, 0.34), rough=0.45))
    # Outer white-blue space helmet shell + blue ring opening
    p.append(_paint(_sphere(0.37, (0, 0.81, -0.05), (1.06, 1.04, 0.95)), WHITE, metal=0.18, rough=0.28))
    p.append(_paint(_torus(0.31, 0.045, (0, 0.80, 0.14), rot=(90, 0, 0)), BLUE, metal=0.35, rough=0.25))
    # Top antenna nub + backpack
    p.append(_paint(_cone(0.06, 0.12, (0, 1.22, -0.02)), WHITE, metal=0.2, rough=0.3))
    p.append(_paint(_box((0.30, 0.30, 0.16), (0, 0.42, -0.24)), (0.85, 0.92, 1.0), metal=0.2, rough=0.35))
    # Blue chest badge
    p.append(_paint(_box((0.18, 0.14, 0.06), (0, 0.41, 0.25)), BLUE, metal=0.3, rough=0.3))
    return p


# 4. Ksatria Penguin
def build_chibi_penguin():
    p = []
    _base_chibi(p, BLUE, GOLD, BLUE, wave_right=False)
    # Lighter cyan belly & face patch
    p.append(_paint(_sphere(0.22, (0, 0.38, 0.08), (0.95, 1.0, 0.85)), (0.28, 0.72, 0.98)))
    p.append(_paint(_sphere(0.24, (0, 0.78, 0.10), (1.05, 0.92, 0.82)), (0.30, 0.76, 0.99)))
    _cute_eyes(p, y=0.81, z=0.30, dx=0.11, cheek=False)
    # Cute orange penguin beak
    p.append(_paint(_cone(0.055, 0.11, (0, 0.75, 0.34), rot=(90, 0, 0)), ORANGE, rough=0.35))
    # Gold helmet crest & shoulder pauldrons
    p.append(_paint(_box((0.12, 0.14, 0.22), (0, 1.13, 0.02)), NAVY, metal=0.45, rough=0.25))
    p.append(_paint(_box((0.06, 0.11, 0.26), (0, 1.16, 0.02)), GOLD, metal=0.75, rough=0.20))
    for sx in (-1, 1):
        p.append(_paint(_sphere(0.115, (sx * 0.29, 0.51, 0), (1.1, 0.75, 1.0)), GOLD, metal=0.7, rough=0.22))
    return p


# 5. Ondel Ceria
def build_chibi_ondel():
    p = []
    _base_chibi(p, BLUE, GOLD, SKIN, wave_right=False)
    _cute_eyes(p, y=0.80, z=0.30, dx=0.105)
    # Red helmet/hood framing cute face
    p.append(_paint(_sphere(0.35, (0, 0.81, -0.04), (1.06, 1.02, 0.96)), RED, metal=0.12, rough=0.35))
    # Red side ear pods
    for sx in (-1, 1):
        p.append(_paint(_cyl(0.085, 0.06, (sx * 0.36, 0.79, 0), rot=(0, 0, 90)), RED, metal=0.2, rough=0.3))
        p.append(_paint(_sphere(0.045, (sx * 0.39, 0.79, 0)), GOLD, metal=0.6, rough=0.25))
    # 5 colorful Kembang Kelapa pom-pom spheres fanned on top!
    kembang = [
        (-0.26, 1.24, -40, BLUE),
        (-0.14, 1.32, -20, ORANGE),
        (0.00,  1.35,   0, CYAN),
        (0.14,  1.32,  20, GOLD),
        (0.26,  1.24,  40, GREEN),
    ]
    for kx, ky, ang, col in kembang:
        p.append(_paint(_cyl(0.015, 0.24, (kx * 0.65, ky - 0.11, -0.02), rot=(0, 0, -ang)), GOLD, metal=0.6, rough=0.3))
        p.append(_paint(_sphere(0.078, (kx, ky, -0.02)), col, metal=0.15, rough=0.30))
    return p


# 6. Shogun Cyber
def build_chibi_shogun():
    p = []
    _base_chibi(p, BLUE, GOLD, SKIN, wave_right=False)
    # Dark cyber visor mask + glowing cyan eyes
    p.append(_paint(_box((0.40, 0.14, 0.14), (0, 0.80, 0.26)), EYE_DARK, metal=0.5, rough=0.12))
    for sx in (-1, 1):
        p.append(_paint(_sphere(0.042, (sx * 0.10, 0.80, 0.33), (1.1, 0.75, 0.5)), CYAN, emissive=(0.15, 0.85, 1.0)))
    # Navy Samurai Kabuto helmet dome + flared brim
    p.append(_paint(_sphere(0.35, (0, 0.90, -0.01), (1.08, 0.82, 1.05)), NAVY, metal=0.45, rough=0.25))
    p.append(_paint(_cyl(0.42, 0.055, (0, 0.91, -0.02)), NAVY, metal=0.45, rough=0.25))
    p.append(_paint(_torus(0.39, 0.022, (0, 0.91, -0.02)), BLUE, metal=0.4, rough=0.25))
    # Bold Golden V-horn crest!
    for sx in (-1, 1):
        p.append(_paint(_box((0.07, 0.30, 0.045), (sx * 0.13, 1.15, 0.22), rot=(0, 0, -sx * 28)), GOLD, metal=0.80, rough=0.18))
    p.append(_paint(_sphere(0.06, (0, 1.04, 0.25)), GOLD, metal=0.8, rough=0.18))
    return p


# 7. Kucing Disko
def build_chibi_kucing_disko():
    p = []
    # Faceted silver-white metallic disco cat (sub=2 gives crisp polygonal disco facets!)
    _base_chibi(p, (0.88, 0.91, 0.96), PINK, (0.90, 0.93, 0.98), wave_right=False, head_sub=2)
    # Glowing square cyan LED eyes
    for sx in (-1, 1):
        p.append(_paint(_box((0.095, 0.095, 0.04), (sx * 0.115, 0.81, 0.315)), CYAN, emissive=(0.2, 0.92, 1.0)))
    # Pointed cat ears with neon pink inner triangles
    for sx in (-1, 1):
        p.append(_paint(_cone(0.11, 0.24, (sx * 0.20, 1.11, 0.0), rot=(0, 0, -sx * 16), sec=4), (0.92, 0.95, 1.0), metal=0.45, rough=0.22))
        p.append(_paint(_cone(0.065, 0.16, (sx * 0.20, 1.10, 0.055), rot=(0, 0, -sx * 16), sec=4), PINK, emissive=(0.55, 0.08, 0.45)))
    # Neon magenta collar ring
    p.append(_paint(_torus(0.24, 0.042, (0, 0.56, 0)), PINK, metal=0.25, rough=0.20, emissive=(0.55, 0.08, 0.45)))
    return p


# 8. Ninja Beat
def build_chibi_ninja_beat():
    p = []
    _base_chibi(p, BLUE, GOLD, SKIN, wave_right=False)
    _cute_eyes(p, y=0.81, z=0.30, dx=0.105, cheek=False)
    # Ninja hood (top & lower face mask covering mouth)
    p.append(_paint(_sphere(0.345, (0, 0.85, -0.03), (1.06, 0.98, 1.0)), BLUE, metal=0.15, rough=0.35))
    p.append(_paint(_cyl(0.33, 0.18, (0, 0.67, 0.02)), NAVY, metal=0.12, rough=0.40))
    # Cyan cyber headphones
    _headphones(p, BLUE, NAVY, y=0.81, r=0.36)
    # Bright orange ribbon topknot bow on head
    p.append(_paint(_sphere(0.08, (0, 1.16, -0.02)), ORANGE, rough=0.4))
    for sx in (-1, 1):
        p.append(_paint(_capsule(0.055, 0.14, (sx * 0.11, 1.18, -0.03), rot=(0, 0, sx * 65)), ORANGE, rough=0.4))
    return p


# 9. Samurai Kabuto (Samurai Muda Emas)
def build_chibi_samurai_muda():
    p = []
    _base_chibi(p, BLUE, GOLD, SKIN, wave_right=True)
    _cute_eyes(p, y=0.79, z=0.30, dx=0.105)
    # Warm brown bangs under helmet
    for bx in (-0.13, 0.0, 0.13):
        p.append(_paint(_sphere(0.085, (bx, 0.92, 0.21), (1.05, 0.85, 0.7)), BROWN, rough=0.5))
    # Blue-gold Kabuto helmet
    p.append(_paint(_sphere(0.35, (0, 0.91, -0.01), (1.08, 0.80, 1.04)), NAVY, metal=0.45, rough=0.25))
    p.append(_paint(_cyl(0.41, 0.05, (0, 0.91, -0.01)), BLUE, metal=0.4, rough=0.25))
    # Crescent gold horns + yellow side drum rolls!
    for sx in (-1, 1):
        p.append(_paint(_box((0.06, 0.27, 0.04), (sx * 0.12, 1.14, 0.22), rot=(0, 0, -sx * 32)), GOLD, metal=0.78, rough=0.18))
        p.append(_paint(_cyl(0.085, 0.11, (sx * 0.40, 0.82, 0.02), rot=(0, 0, 90)), GOLD, metal=0.65, rough=0.22))
    p.append(_paint(_sphere(0.055, (0, 1.03, 0.25)), GOLD, metal=0.8, rough=0.18))
    return p


# 10. Panda Beat
def build_chibi_panda_beat():
    p = []
    _base_chibi(p, WHITE, BLUE, WHITE, wave_right=False)
    # Blue vest side wraps
    p.append(_paint(_cyl(0.275, 0.16, (0, 0.36, 0)), BLUE, rough=0.38))
    p.append(_paint(_sphere(0.22, (0, 0.39, 0.10), (0.92, 0.95, 0.80)), WHITE, rough=0.42))
    # Cute dark panda eye patches + glossy eyes + rosy cheeks + black nose
    for sx in (-1, 1):
        p.append(_paint(_sphere(0.088, (sx * 0.115, 0.80, 0.275), (1.05, 1.15, 0.42)), EYE_DARK, rough=0.55))
        p.append(_paint(_sphere(0.044, (sx * 0.11, 0.80, 0.315), (0.9, 1.05, 0.5)), (0.02, 0.03, 0.05), metal=0.2, rough=0.06))
        p.append(_paint(_sphere(0.017, (sx * 0.11 + 0.015, 0.822, 0.335)), WHITE, emissive=(0.4, 0.4, 0.4)))
        p.append(_paint(_sphere(0.038, (sx * 0.19, 0.72, 0.26), (1.15, 0.72, 0.45)), CHEEK, rough=0.6))
        # Round black panda ears
        p.append(_paint(_sphere(0.105, (sx * 0.24, 1.07, 0.0)), EYE_DARK, rough=0.55))
    p.append(_paint(_sphere(0.032, (0, 0.74, 0.325), (1.2, 0.8, 0.7)), EYE_DARK))
    # Big cyan-blue headphones
    _headphones(p, CYAN, BLUE, y=0.80, r=0.36)
    return p


# 11. Malaikat Surga
def build_chibi_malaikat():
    p = []
    _base_chibi(p, WHITE, GOLD, SKIN, wave_right=False)
    _cute_eyes(p, y=0.80, z=0.30, dx=0.105)
    # Gold robe front trim strips
    p.append(_paint(_box((0.08, 0.32, 0.06), (0, 0.36, 0.25)), GOLD, metal=0.65, rough=0.22))
    # Floating glowing golden halo ring above head!
    p.append(_paint(_torus(0.22, 0.032, (0, 1.24, 0.0)), GOLD, metal=0.75, rough=0.16, emissive=(0.55, 0.40, 0.05)))
    # Cute feathered angel wings on back
    for sx in (-1, 1):
        p.append(_paint(_sphere(0.17, (sx * 0.31, 0.52, -0.18), (1.45, 0.72, 0.32)), WHITE, rough=0.35))
        p.append(_paint(_sphere(0.13, (sx * 0.35, 0.40, -0.19), (1.25, 0.60, 0.28)), GOLD, metal=0.5, rough=0.28))
    return p


BUILDERS = [
    ("chibi_pangeran",     build_chibi_pangeran),
    ("chibi_robot",        build_chibi_robot),
    ("chibi_astronot",     build_chibi_astronot),
    ("chibi_penguin",      build_chibi_penguin),
    ("chibi_ondel",        build_chibi_ondel),
    ("chibi_shogun",       build_chibi_shogun),
    ("chibi_kucing_disko", build_chibi_kucing_disko),
    ("chibi_ninja_beat",   build_chibi_ninja_beat),
    ("chibi_samurai_muda", build_chibi_samurai_muda),
    ("chibi_panda_beat",   build_chibi_panda_beat),
    ("chibi_malaikat",     build_chibi_malaikat),
]


def export_normalized(name, parts, target_h=1.35):
    scene = trimesh.Scene()
    for i, m in enumerate(parts):
        scene.add_geometry(m, node_name=f"{name}_{i}")
    bounds = scene.bounds
    ymin = bounds[0][1]
    ymax = bounds[1][1]
    h = max(1e-4, ymax - ymin)
    cx = 0.5 * (bounds[0][0] + bounds[1][0])
    cz = 0.5 * (bounds[0][2] + bounds[1][2])
    scale = target_h / h
    for geom in scene.geometry.values():
        geom.apply_translation([-cx, -ymin, -cz])
        geom.apply_scale(scale)
    out_path = os.path.join(OUT_DIR, f"{name}.glb")
    scene.export(out_path)
    nb = scene.bounds
    kb = os.path.getsize(out_path) / 1024.0
    print(f"OK {name:20s} -> {kb:6.1f} KB | H={nb[1][1]-nb[0][1]:.3f} Ymin={nb[0][1]:.3f}")


if __name__ == "__main__":
    for cid, fn in BUILDERS:
        export_normalized(cid, fn(), target_h=1.35)
    print("DONE ALL 11 POSTER CHIBI PAWNS!")
