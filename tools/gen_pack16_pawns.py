#!/usr/bin/env python3
"""Generate 16 additional high-aesthetic Chibi 3D pawns to reach an exact 50-character roster."""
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
    "DeepRed":      ([0.78, 0.14, 0.16, 1.0], 0.16, 0.34, [0, 0, 0]),
    "IceBlue":      ([0.66, 0.90, 1.00, 1.0], 0.18, 0.18, [0.18, 0.46, 0.76]),
    "LavaOrange":   ([1.00, 0.38, 0.08, 1.0], 0.08, 0.26, [0.85, 0.26, 0.04]),
    "Emerald":      ([0.14, 0.76, 0.42, 1.0], 0.12, 0.30, [0.04, 0.24, 0.12]),
}


def _sp(rx, ry, rz, cx=0, cy=0, cz=0, sub=2):
    m = trimesh.creation.icosphere(subdivisions=sub, radius=1.0)
    m.apply_scale([rx, ry, rz])
    m.apply_translation([cx, cy, cz])
    return m


def _cyl(r, h, cx=0, cy=0, cz=0, sec=16, rx=0.0, ry=0.0, rz=0.0):
    m = trimesh.creation.cylinder(radius=r, height=h, sections=sec)
    # trimesh cylinder defaults to Z-axis -> rotate 90 deg around X so height is along Y-axis
    m.apply_transform(rotation_matrix(math.radians(90), [1, 0, 0]))
    if rx: m.apply_transform(rotation_matrix(math.radians(rx), [1, 0, 0]))
    if ry: m.apply_transform(rotation_matrix(math.radians(ry), [0, 1, 0]))
    if rz: m.apply_transform(rotation_matrix(math.radians(rz), [0, 0, 1]))
    m.apply_translation([cx, cy, cz])
    return m


def _cone(r, h, cx=0, cy=0, cz=0, sec=14, rx=0.0, ry=0.0, rz=0.0):
    m = trimesh.creation.cone(radius=r, height=h, sections=sec)
    m.apply_transform(rotation_matrix(math.radians(-90), [1, 0, 0]))
    if rx: m.apply_transform(rotation_matrix(math.radians(rx), [1, 0, 0]))
    if ry: m.apply_transform(rotation_matrix(math.radians(ry), [0, 1, 0]))
    if rz: m.apply_transform(rotation_matrix(math.radians(rz), [0, 0, 1]))
    m.apply_translation([cx, cy, cz])
    return m


def _cap(r, h, cx=0, cy=0, cz=0, sec=12, rx=0.0, ry=0.0, rz=0.0):
    m = trimesh.creation.capsule(height=h, radius=r, count=[6, sec])
    m.apply_transform(rotation_matrix(math.radians(90), [1, 0, 0]))
    if rx: m.apply_transform(rotation_matrix(math.radians(rx), [1, 0, 0]))
    if ry: m.apply_transform(rotation_matrix(math.radians(ry), [0, 1, 0]))
    if rz: m.apply_transform(rotation_matrix(math.radians(rz), [0, 0, 1]))
    m.apply_translation([cx, cy, cz])
    return m


def _tor(maj, minr, cx=0, cy=0, cz=0, rx=90.0, ry=0.0, rz=0.0):
    m = trimesh.creation.torus(major_radius=maj, minor_radius=minr, major_sections=18, minor_sections=8)
    if rx: m.apply_transform(rotation_matrix(math.radians(rx), [1, 0, 0]))
    if ry: m.apply_transform(rotation_matrix(math.radians(ry), [0, 1, 0]))
    if rz: m.apply_transform(rotation_matrix(math.radians(rz), [0, 0, 1]))
    m.apply_translation([cx, cy, cz])
    return m


def _ped():
    return [
        (_cyl(0.35, 0.06, 0, 0.03, 0, 18), "DarkArmor"),
        (_cyl(0.32, 0.05, 0, 0.08, 0, 18), "TeamAccent"),
        (_tor(0.32, 0.020, 0, 0.065, 0), "GoldTrim"),
        (_tor(0.29, 0.014, 0, 0.105, 0), "TeamGlow"),
    ]


def _chibi(body="TeamPrimary", face="SkinFace", arm_x=0.26, eyes=True):
    p = _ped()
    for s in (-1, 1):
        p.append((_cap(0.082, 0.18, s * 0.105, 0.22, 0.01), "DarkArmor"))
        p.append((_sp(0.092, 0.062, 0.11, s * 0.105, 0.145, 0.03, 1), "TeamAccent"))
    p.append((_sp(0.23, 0.24, 0.19, 0, 0.52, 0, 2), body))
    p.append((_tor(0.21, 0.026, 0, 0.37, 0), "GoldTrim"))
    for s in (-1, 1):
        p.append((_cap(0.064, 0.19, s * arm_x, 0.50, 0.02, rz=s * 18), body))
        p.append((_sp(0.068, 0.068, 0.068, s * (arm_x + 0.04), 0.39, 0.04, 1), "PearlWhite"))
        p.append((_sp(0.090, 0.082, 0.090, s * (arm_x - 0.02), 0.64, 0.0, 1), "TeamAccent"))
    p.append((_sp(0.25, 0.235, 0.235, 0, 0.94, 0.01, 2), face))
    if eyes:
        for s in (-1, 1):
            p.append((_sp(0.050, 0.058, 0.028, s * 0.092, 0.94, 0.22, 1), "EyeWhite"))
            p.append((_sp(0.032, 0.040, 0.024, s * 0.092, 0.938, 0.236, 1), "EyeDark"))
            p.append((_sp(0.012, 0.012, 0.011, s * 0.080, 0.955, 0.250, 1), "PearlWhite"))
    return p


def build_arjuna_panah():
    p = _chibi("TeamPrimary", "SkinFace")
    p.append((_tor(0.22, 0.028, 0, 0.56, 0.0, rx=45, rz=35), "GoldTrim"))
    p.append((_sp(0.26, 0.20, 0.25, 0, 1.01, -0.02, 2), "DarkArmor"))
    # Gelung supit urang melengkung emas
    p.append((_tor(0.14, 0.042, 0, 1.18, -0.08, rx=0, ry=90), "GoldTrim"))
    p.append((_sp(0.055, 0.055, 0.04, 0, 1.10, 0.22, 1), "TeamGlow"))
    # Busur cahaya di tangan kiri
    p.append((_tor(0.26, 0.022, -0.34, 0.62, 0.10, rx=0, ry=90), "GoldTrim"))
    p.append((_cyl(0.015, 0.48, -0.34, 0.62, 0.16, 10, rx=90), "TeamGlow"))
    return p


def build_bima_gada():
    p = _chibi("TeamAccent", "SkinFace", arm_x=0.30)
    p.append((_sp(0.27, 0.27, 0.22, 0, 0.54, 0, 2), "TeamPrimary"))
    p.append((_tor(0.25, 0.036, 0, 0.37, 0), "GoldTrim"))
    p.append((_sp(0.08, 0.08, 0.04, 0, 0.56, 0.21, 1), "TeamGlow"))
    # Mahkota sabit Bima
    p.append((_cyl(0.18, 0.09, 0, 1.15, 0, 16), "GoldTrim"))
    p.append((_tor(0.16, 0.036, 0, 1.24, -0.06, rx=0, ry=90), "GoldTrim"))
    # Gada raksasa di tangan kanan
    p.append((_cyl(0.028, 0.52, 0.38, 0.62, 0.08, 12), "DarkArmor"))
    p.append((_sp(0.12, 0.16, 0.12, 0.38, 0.94, 0.08, 2), "GoldTrim"))
    p.append((_tor(0.12, 0.022, 0.38, 0.94, 0.08), "TeamGlow"))
    return p


def build_patih_gajah():
    p = _chibi("TeamPrimary", "SkinFace")
    # Mahkota Majapahit bertingkat
    p.append((_cyl(0.21, 0.10, 0, 1.15, 0, 16), "GoldTrim"))
    p.append((_cone(0.16, 0.26, 0, 1.18, 0, 16), "GoldTrim"))
    p.append((_sp(0.045, 0.045, 0.045, 0, 1.44, 0, 1), "TeamGlow"))
    # Perisai bundar di kiri & keris emas di kanan
    p.append((_cyl(0.18, 0.04, -0.34, 0.52, 0.10, 16, rx=90, ry=25), "GoldTrim"))
    p.append((_sp(0.07, 0.07, 0.03, -0.36, 0.52, 0.12, 1), "TeamGlow"))
    p.append((_cone(0.035, 0.42, 0.34, 0.46, 0.10, 10, rx=20), "GoldTrim"))
    return p


def build_rangda_api():
    p = _chibi("DarkArmor", "PearlWhite")
    # Surai api & rambut gelap
    p.append((_sp(0.28, 0.25, 0.24, 0, 0.96, -0.06, 2), "DarkArmor"))
    p.append((_sp(0.24, 0.28, 0.07, 0, 0.50, -0.20, 1), "DeepRed"))
    # Mahkota api LavaOrange + tanduk
    for ox, h, ang in [(-0.14, 0.22, 22), (0.0, 0.28, 0), (0.14, 0.22, -22)]:
        p.append((_cone(0.055, h, ox, 1.14, 0, 12, rz=ang), "LavaOrange"))
    p.append((_sp(0.05, 0.05, 0.03, 0, 1.07, 0.22, 1), "TeamGlow"))
    # Bola api melayang di tangan kanan
    p.append((_sp(0.095, 0.095, 0.095, 0.35, 0.62, 0.10, 2), "LavaOrange"))
    p.append((_tor(0.12, 0.015, 0.35, 0.62, 0.10, rx=35), "GoldTrim"))
    return p


def build_reog_singa():
    p = _chibi("TeamPrimary", "GoldTrim")
    # Kepala singa gagah + surai
    for k in range(8):
        a = math.radians(k * 45.0)
        p.append((_sp(0.08, 0.08, 0.07, math.cos(a) * 0.26, 0.94 + math.sin(a) * 0.24, -0.04, 1), "DeepRed"))
    # Kipas merak Reog melingkar di belakang kepala (compact width <= 0.96)
    for k in range(7):
        ang = math.radians(-75 + k * 25)
        fx = math.sin(ang) * 0.42
        fy = 1.05 + math.cos(ang) * 0.40
        p.append((_sp(0.09, 0.14, 0.03, fx, fy, -0.14, 1), "TeamPrimary" if k % 2 == 0 else "GoldTrim"))
        p.append((_sp(0.038, 0.038, 0.025, fx * 1.04, fy * 1.02, -0.11, 1), "TeamGlow"))
    return p


def build_cyber_dj():
    p = _chibi("DarkArmor", "SkinFace", eyes=False)
    # Visor neon lebar
    p.append((_sp(0.22, 0.085, 0.12, 0, 0.94, 0.16, 2), "NeonCyan"))
    # Headphone DJ besar kiri-kanan + band atas
    p.append((_tor(0.27, 0.026, 0, 0.96, 0, rx=0), "TeamPrimary"))
    for s in (-1, 1):
        p.append((_cyl(0.11, 0.08, s * 0.28, 0.94, 0.0, 16, rz=90), "TeamPrimary"))
        p.append((_tor(0.09, 0.018, s * 0.31, 0.94, 0.0, rx=0, ry=90), "NeonMagenta"))
    # Kerah jaket & equalizer dada
    p.append((_tor(0.20, 0.040, 0, 0.72, 0), "TeamAccent"))
    p.append((_sp(0.12, 0.06, 0.04, 0, 0.54, 0.19, 1), "TeamGlow"))
    return p


def build_drone_bot():
    p = _ped()
    # Cincin antigravitasi melayang
    p.append((_tor(0.24, 0.024, 0, 0.24, 0), "TeamGlow"))
    # Tubuh kapsul robot melayang
    p.append((_sp(0.25, 0.27, 0.23, 0, 0.62, 0, 2), "PearlWhite"))
    p.append((_tor(0.25, 0.028, 0, 0.60, 0), "TeamPrimary"))
    # Layar wajah gelap + 2 mata neon
    p.append((_sp(0.19, 0.14, 0.10, 0, 0.70, 0.16, 2), "DarkArmor"))
    for s in (-1, 1):
        p.append((_sp(0.046, 0.046, 0.025, s * 0.075, 0.71, 0.25, 1), "TeamGlow"))
        p.append((_sp(0.08, 0.14, 0.06, s * 0.31, 0.62, 0, 1), "TeamAccent"))
    # Antena ganda + orb
    for s in (-1, 1):
        p.append((_cyl(0.018, 0.22, s * 0.12, 0.96, 0, 10, rz=s * -16), "GoldTrim"))
        p.append((_sp(0.045, 0.045, 0.045, s * 0.16, 1.08, 0, 1), "NeonCyan"))
    return p


def build_valkyrie_neon():
    p = _chibi("PearlWhite", "SkinFace")
    p.append((_sp(0.27, 0.21, 0.26, 0, 1.01, -0.01, 2), "TeamPrimary"))
    p.append((_tor(0.25, 0.022, 0, 1.06, 0), "GoldTrim"))
    # Sayap helm kristal di kiri & kanan
    for s in (-1, 1):
        p.append((_cone(0.06, 0.24, s * 0.26, 1.04, -0.04, 12, rz=s * -62), "NeonCyan"))
        p.append((_sp(0.11, 0.09, 0.11, s * 0.26, 0.66, 0, 1), "GoldTrim"))
    # Tombak cahaya panjang
    p.append((_cyl(0.020, 0.95, 0.35, 0.65, 0.06, 12), "GoldTrim"))
    p.append((_cone(0.055, 0.24, 0.35, 1.12, 0.06, 12), "TeamGlow"))
    return p


def build_mecha_wolf():
    p = _chibi("DarkArmor", "TeamPrimary", eyes=False)
    # Moncong serigala cyber + visor mata neon
    p.append((_cone(0.11, 0.18, 0, 0.89, 0.20, 12, rx=90), "PearlWhite"))
    for s in (-1, 1):
        p.append((_sp(0.052, 0.032, 0.028, s * 0.095, 0.96, 0.22, 1), "TeamGlow"))
        # Telinga serigala lancip
        p.append((_cone(0.075, 0.24, s * 0.15, 1.12, -0.02, 12, rz=s * -16), "TeamAccent"))
        p.append((_cone(0.042, 0.16, s * 0.15, 1.14, 0.02, 10, rz=s * -16), "TeamGlow"))
    p.append((_sp(0.11, 0.11, 0.04, 0, 0.56, 0.19, 1), "TeamGlow"))
    return p


def build_time_mage():
    p = _chibi("TeamAccent", "SkinFace")
    # Topi penyihir bergelang jam emas
    p.append((_cyl(0.32, 0.04, 0, 1.12, 0, 20), "TeamPrimary"))
    p.append((_cone(0.20, 0.38, 0, 1.13, -0.02, 16, rx=-12), "TeamPrimary"))
    p.append((_tor(0.21, 0.024, 0, 1.16, 0), "GoldTrim"))
    # Cincin halo waktu melayang di belakang punggung
    p.append((_tor(0.32, 0.022, 0, 0.78, -0.22, rx=0), "GoldTrim"))
    p.append((_tor(0.25, 0.015, 0, 0.78, -0.22, rx=0), "TeamGlow"))
    # Tongkat jam pasir
    p.append((_cyl(0.020, 0.84, 0.35, 0.58, 0.08, 12), "GoldTrim"))
    p.append((_cone(0.06, 0.10, 0.35, 1.00, 0.08, 12), "TeamGlow"))
    p.append((_cone(0.06, 0.10, 0.35, 1.16, 0.08, 12, rx=180), "TeamGlow"))
    return p


def build_frost_king():
    p = _chibi("IceBlue", "PearlWhite")
    p.append((_sp(0.23, 0.28, 0.06, 0, 0.48, -0.20, 1), "TeamPrimary"))
    # Mahkota kristal es 5 puncak
    p.append((_cyl(0.19, 0.08, 0, 1.15, 0, 16), "IceBlue"))
    for k in range(5):
        ang = math.radians(k * 72.0)
        p.append((_cone(0.042, 0.22, math.cos(ang) * 0.14, 1.18, math.sin(ang) * 0.14, 10), "TeamGlow" if k == 0 else "IceBlue"))
    # Tongkat kristal es
    p.append((_cyl(0.022, 0.86, 0.35, 0.58, 0.08, 12), "IceBlue"))
    p.append((_sp(0.075, 0.10, 0.075, 0.35, 1.06, 0.08, 1), "TeamGlow"))
    return p


def build_lava_golem():
    p = _chibi("DarkArmor", "DarkArmor", arm_x=0.31, eyes=False)
    p.append((_sp(0.28, 0.28, 0.23, 0, 0.55, 0, 2), "DarkArmor"))
    # Inti retakan lava menyala di dada & mata
    p.append((_sp(0.13, 0.13, 0.05, 0, 0.56, 0.21, 1), "LavaOrange"))
    for s in (-1, 1):
        p.append((_sp(0.052, 0.036, 0.028, s * 0.095, 0.95, 0.22, 1), "LavaOrange"))
        p.append((_sp(0.13, 0.12, 0.13, s * 0.31, 0.68, 0, 1), "DarkArmor"))
        p.append((_cone(0.058, 0.22, s * 0.15, 1.12, 0, 12, rz=s * -24), "LavaOrange"))
    return p


def build_pirate_gold():
    p = _chibi("TeamPrimary", "SkinFace")
    # Topi tricorn bajak laut
    p.append((_cyl(0.32, 0.05, 0, 1.12, 0, 18), "DarkArmor"))
    p.append((_sp(0.22, 0.16, 0.22, 0, 1.20, 0, 2), "DarkArmor"))
    p.append((_sp(0.055, 0.055, 0.03, 0, 1.22, 0.20, 1), "GoldTrim"))
    # Penutup mata bajak laut di kiri
    p.append((_sp(0.058, 0.058, 0.032, -0.092, 0.94, 0.238, 1), "DarkArmor"))
    # Pedang lengkung di kanan
    p.append((_cyl(0.022, 0.12, 0.34, 0.42, 0.08, 10, rx=22), "GoldTrim"))
    p.append((_cap(0.026, 0.34, 0.36, 0.62, 0.16, 10, rx=22, rz=-12), "PearlWhite"))
    return p


def build_kucing_hoki():
    p = _chibi("PearlWhite", "PearlWhite")
    # Telinga kucing + bagian dalam merah/emas
    for s in (-1, 1):
        p.append((_cone(0.085, 0.20, s * 0.15, 1.10, 0, 12, rz=s * -18), "PearlWhite"))
        p.append((_cone(0.048, 0.13, s * 0.15, 1.12, 0.03, 10, rz=s * -18), "DeepRed"))
    # Kalung merah & lonceng emas besar
    p.append((_tor(0.21, 0.035, 0, 0.72, 0), "DeepRed"))
    p.append((_sp(0.075, 0.075, 0.075, 0, 0.68, 0.21, 2), "GoldTrim"))
    # Koin emas hoki di tangan kanan
    p.append((_cyl(0.11, 0.035, 0.34, 0.66, 0.12, 16, rx=90), "GoldTrim"))
    p.append((_sp(0.045, 0.045, 0.025, 0.34, 0.66, 0.14, 1), "TeamGlow"))
    return p


def build_komodo_ksatria():
    p = _chibi("Emerald", "Emerald")
    # Moncong komodo & sisik punggung bercahaya
    p.append((_sp(0.12, 0.09, 0.16, 0, 0.88, 0.20, 2), "Emerald"))
    for k, (cy, cz) in enumerate([(1.14, -0.06), (0.98, -0.22), (0.76, -0.22), (0.54, -0.20)]):
        p.append((_cone(0.055, 0.14, 0, cy, cz, 10, rx=-75 if k > 0 else -15), "TeamGlow" if k % 2 == 0 else "GoldTrim"))
    # Pelindung dada & tombak emas
    p.append((_sp(0.14, 0.14, 0.05, 0, 0.56, 0.19, 1), "GoldTrim"))
    p.append((_cyl(0.022, 0.88, 0.35, 0.60, 0.08, 12), "GoldTrim"))
    p.append((_cone(0.055, 0.20, 0.35, 1.04, 0.08, 12), "TeamPrimary"))
    return p


def build_naga_barongsai():
    p = _chibi("DeepRed", "PearlWhite")
    # Kepala barongsai meriah berbulu mutiara + tanduk emas tunggal
    for k in range(8):
        a = math.radians(k * 45.0)
        p.append((_sp(0.085, 0.085, 0.075, math.cos(a) * 0.27, 0.95 + math.sin(a) * 0.24, -0.03, 1), "PearlWhite"))
    p.append((_sp(0.24, 0.16, 0.20, 0, 1.02, 0.04, 2), "DeepRed"))
    p.append((_cone(0.068, 0.24, 0, 1.15, 0.06, 14), "GoldTrim"))
    p.append((_sp(0.048, 0.048, 0.035, 0, 1.08, 0.22, 1), "TeamGlow"))
    p.append((_tor(0.23, 0.038, 0, 0.70, 0), "GoldTrim"))
    return p


SPECS = [
    ("arjuna_panah", "Arjuna Panah", "Pemanah legendaris Nusantara bergelung emas dengan busur energi bercahaya.", "LEGEND", "av_15.png", build_arjuna_panah),
    ("bima_gada", "Bima Gada", "Ksatria gagah bermahkota sabit emas dengan gada raksasa pemecah arena.", "EPIC", "av_16.png", build_bima_gada),
    ("patih_gajah", "Patih Gajah", "Panglima Nusantara bermahkota Majapahit, perisai bundar, dan keris emas.", "LEGEND", "av_17.png", build_patih_gajah),
    ("rangda_api", "Rangda Api", "Sosok mistis bermahkota nyala lava dengan bola api melayang di tangan.", "EPIC", "av_18.png", build_rangda_api),
    ("reog_singa", "Reog Singa", "Penjaga Reog Nusantara bermahkota kipas merak emas megah bercahaya.", "LEGEND", "av_19.png", build_reog_singa),
    ("cyber_dj", "Cyber DJ", "Musisi futuristik ber-headphone neon ganda dan visor cyan bercahaya.", "RARE", "av_20.png", build_cyber_dj),
    ("drone_bot", "Drone Bot", "Robot chibi melayang di atas cincin antigravitasi dengan antena ganda.", "RARE", "av_21.png", build_drone_bot),
    ("valkyrie_neon", "Valkyrie Neon", "Ksatria langit bersayap kristal cyan dengan tombak cahaya panjang.", "LEGEND", "av_22.png", build_valkyrie_neon),
    ("mecha_wolf", "Mecha Wolf", "Serigala cyber bertelinga lancip dengan visor mata neon menyala.", "EPIC", "av_23.png", build_mecha_wolf),
    ("time_mage", "Penjaga Waktu", "Penyihir ruang-waktu berhalo jam emas dan tongkat jam pasir bercahaya.", "LEGEND", "av_24.png", build_time_mage),
    ("frost_king", "Raja Es", "Penguasa salju bermahkota kristal es lima puncak dan tongkat beku.", "EPIC", "av_25.png", build_frost_king),
    ("lava_golem", "Golem Lava", "Penjaga batu gelap berinti magma oranye menyala dan tanduk lava.", "EPIC", "av_26.png", build_lava_golem),
    ("pirate_gold", "Kapten Bajak", "Kapten bajak laut bertopi tricorn emas dan pedang lengkung tajam.", "RARE", "av_27.png", build_pirate_gold),
    ("kucing_hoki", "Kucing Hoki", "Kucing keberuntungan berlonceng emas pembawa koin hoki bercahaya.", "RARE", "av_28.png", build_kucing_hoki),
    ("komodo_ksatria", "Komodo Ksatria", "Ksatria komodo Nusantara bersisik punggung neon dengan tombak emas.", "EPIC", "av_29.png", build_komodo_ksatria),
    ("naga_barongsai", "Singa Barongsai", "Barongsai meriah berbulu mutiara, tanduk emas, dan permata dahi neon.", "LEGEND", "av_30.png", build_naga_barongsai),
]


def normalize_parts(parts, target_h=1.35, max_fp=1.00):
    all_v = np.vstack([m.vertices for m, _ in parts])
    mins, maxs = all_v.min(axis=0), all_v.max(axis=0)
    cx, cz, ymin = (mins[0] + maxs[0]) * 0.5, (mins[2] + maxs[2]) * 0.5, mins[1]
    w, h, d = maxs[0] - mins[0], maxs[1] - mins[1], maxs[2] - mins[2]
    sc = target_h / max(h, 0.1)
    if w * sc > max_fp: sc = min(sc, max_fp / w)
    if d * sc > max_fp: sc = min(sc, max_fp / d)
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
    grouped = {}
    for m, mname in parts:
        grouped.setdefault(mname, []).append(m)
    bin_chunks, buffer_views, accessors, primitives = [], [], [], []
    mat_order = list(grouped.keys())
    offset = 0
    for m_idx, mname in enumerate(mat_order):
        merged = trimesh.util.concatenate(grouped[mname])
        v = np.asarray(merged.vertices, dtype=np.float32)
        n = np.asarray(merged.vertex_normals, dtype=np.float32)
        idx = np.asarray(merged.faces.reshape(-1), dtype=np.uint32)

        vbytes = v.tobytes(); pad = align4(len(vbytes)) - len(vbytes)
        bv_v = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(vbytes), "target": 34962})
        bin_chunks.append(vbytes + b"\x00" * pad)
        acc_v = len(accessors)
        accessors.append({"bufferView": bv_v, "componentType": 5126, "count": len(v), "type": "VEC3",
                          "min": [float(x) for x in v.min(axis=0)], "max": [float(x) for x in v.max(axis=0)]})
        offset += len(vbytes) + pad

        nbytes = n.tobytes(); pad = align4(len(nbytes)) - len(nbytes)
        bv_n = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(nbytes), "target": 34962})
        bin_chunks.append(nbytes + b"\x00" * pad)
        acc_n = len(accessors)
        accessors.append({"bufferView": bv_n, "componentType": 5126, "count": len(n), "type": "VEC3"})
        offset += len(nbytes) + pad

        ibytes = idx.tobytes(); pad = align4(len(ibytes)) - len(ibytes)
        bv_i = len(buffer_views)
        buffer_views.append({"buffer": 0, "byteOffset": offset, "byteLength": len(ibytes), "target": 34963})
        bin_chunks.append(ibytes + b"\x00" * pad)
        acc_i = len(accessors)
        accessors.append({"bufferView": bv_i, "componentType": 5125, "count": len(idx), "type": "SCALAR"})
        offset += len(ibytes) + pad

        primitives.append({"attributes": {"POSITION": acc_v, "NORMAL": acc_n}, "indices": acc_i, "material": m_idx})

    materials = []
    for mname in mat_order:
        color, metal, rough, emis = MATS[mname]
        mat = {"name": mname, "doubleSided": True, "pbrMetallicRoughness": {
            "baseColorFactor": color, "metallicFactor": metal, "roughnessFactor": rough}}
        if any(e > 0 for e in emis): mat["emissiveFactor"] = emis
        materials.append(mat)

    blob = b"".join(bin_chunks)
    blob += b"\x00" * (align4(len(blob)) - len(blob))
    gltf = {
        "asset": {"version": "2.0", "generator": "3d-ludo-pack16-pawns"},
        "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": "PawnRoot", "mesh": 0}],
        "meshes": [{"primitives": primitives}], "materials": materials,
        "accessors": accessors, "bufferViews": buffer_views, "buffers": [{"byteLength": len(blob)}],
    }
    jbytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    jbytes += b" " * (align4(len(jbytes)) - len(jbytes))
    total_len = 12 + 8 + len(jbytes) + 8 + len(blob)
    out = bytearray()
    out += b"glTF" + struct.pack("<II", 2, total_len)
    out += struct.pack("<I", len(jbytes)) + b"JSON" + jbytes
    out += struct.pack("<I", len(blob)) + b"BIN\x00" + blob
    return bytes(out)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for pid, name, desc, rar, thumb, fn in SPECS:
        parts = normalize_parts(fn(), target_h=1.35, max_fp=1.00)
        data = build_glb(parts)
        p = OUT / f"{pid}.glb"
        p.write_bytes(data)
        all_v = np.vstack([m.vertices for m, _ in parts])
        tris = sum(len(m.faces) for m, _ in parts)
        mins, maxs = all_v.min(axis=0), all_v.max(axis=0)
        print(f"OK {pid:<18} {len(data)/1024:6.1f} KB | tris={tris:5d} | W={maxs[0]-mins[0]:.2f} H={maxs[1]-mins[1]:.2f} D={maxs[2]-mins[2]:.2f} | Ymin={mins[1]:.3f}")


if __name__ == "__main__":
    main()
