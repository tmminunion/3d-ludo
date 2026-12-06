#!/usr/bin/env python3
"""Generator 10 Core Dadu Futuristik 3D Ludo:
1. Menghasilkan tekstur UV Atlas 3x2 (768x512) -> assets/ludo/dice/atlas_<id>.png
   (koordinat mata dadu presisi D_FRAC=27.5/128, R_FRAC=11.2/128 agar sinkron 100% dengan emisi 3D).
2. Menghasilkan thumbnail pameran 3D Isometrik di atas pedestal reaktor neon (256x256)
   -> assets/ludo/dice/dice_<id>.jpg (seragam dengan gaya dice_cyber_neon.jpg).
"""
from __future__ import annotations

import math
import os
import random
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

CELL = 256
SS = 3
OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ludo", "dice")

D_FRAC = 27.5 / 128.0
R_FRAC = 11.2 / 128.0

LAYOUTS = {
    1: [(0, 0)],
    2: [(-1, -1), (1, 1)],
    3: [(-1, -1), (0, 0), (1, 1)],
    4: [(-1, -1), (1, -1), (-1, 1), (1, 1)],
    5: [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)],
    6: [(-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1)],
}

DICE_SPECS = [
    dict(
        id="quantum_core",
        title="Inti Kuantum",
        body="#081122",
        edge="#00f5ff",
        accent="#0a6bff",
        pip="#00f5ff",
        rim="#d6ffff",
        style="pcb",
        emblem="reactor",
    ),
    dict(
        id="mecha_titanium",
        title="Titanium Mecha",
        body="#1b2434",
        edge="#ff9d00",
        accent="#ff5500",
        pip="#ffb319",
        rim="#fff2cc",
        style="mecha",
        emblem="mecha",
    ),
    dict(
        id="plasma_vortex",
        title="Vorteks Plasma",
        body="#16092e",
        edge="#ff2df7",
        accent="#7b2cff",
        pip="#ff4dff",
        rim="#ffe0ff",
        style="vortex",
        emblem="vortex",
    ),
    dict(
        id="matrix_cipher",
        title="Sandi Matriks",
        body="#07140e",
        edge="#1dff72",
        accent="#00a84f",
        pip="#2bff7a",
        rim="#dcffe8",
        style="matrix",
        emblem="hexcore",
    ),
    dict(
        id="holo_prism",
        title="Prisma Hologram",
        body="#dceeff",
        edge="#00d8ff",
        accent="#ff44cc",
        pip="#0a38b8",
        rim="#ffffff",
        style="holo",
        emblem="prism",
    ),
    dict(
        id="cyber_samurai",
        title="Ronin Siber",
        body="#120a10",
        edge="#ff1e42",
        accent="#ff6a00",
        pip="#ff2448",
        rim="#ffdbe1",
        style="carbon",
        emblem="shuriken",
    ),
    dict(
        id="ion_thruster",
        title="Pendorong Ion",
        body="#0c1d38",
        edge="#5ce1ff",
        accent="#1e7bff",
        pip="#6be8ff",
        rim="#e8fcff",
        style="hex",
        emblem="bolt",
    ),
    dict(
        id="solar_fusion",
        title="Reaktor Surya",
        body="#1f1005",
        edge="#ffd026",
        accent="#ff6a00",
        pip="#ffd428",
        rim="#fff7d1",
        style="fusion",
        emblem="sun",
    ),
    dict(
        id="cryo_zero",
        title="Krio Absolut",
        body="#0a2236",
        edge="#4dffd8",
        accent="#29b6ff",
        pip="#5effde",
        rim="#e6fff9",
        style="cryo",
        emblem="snowflake",
    ),
    dict(
        id="omega_singularity",
        title="Omega Singularitas",
        body="#090714",
        edge="#ffd84d",
        accent="#c83cff",
        pip="#ffd84d",
        rim="#fff4cc",
        style="singularity",
        emblem="omega",
    ),
]


def hexc(h, a: int = 255) -> tuple[int, int, int, int]:
    if isinstance(h, tuple):
        return (h[0], h[1], h[2], a)
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def lerp_c(c1, c2, t: float):
    return tuple(int(round(c1[i] + (c2[i] - c1[i]) * t)) for i in range(4))


def reg_poly(cx: float, cy: float, r: float, n: int, rot_deg: float = -90.0):
    return [
        (cx + r * math.cos(math.radians(rot_deg + i * 360.0 / n)),
         cy + r * math.sin(math.radians(rot_deg + i * 360.0 / n)))
        for i in range(n)
    ]


def draw_emblem(layer: Image.Image, kind: str, cx: float, cy: float, r: float, col, col2):
    d = ImageDraw.Draw(layer)
    w_thin = max(3, int(r * 0.09))
    w_med = max(4, int(r * 0.14))
    if kind == "reactor":
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=col, width=w_med)
        d.ellipse([cx - r * 0.64, cy - r * 0.64, cx + r * 0.64, cy + r * 0.64], outline=col2, width=w_thin)
        for k in range(6):
            a = math.radians(k * 60)
            d.line([(cx + r * 0.66 * math.cos(a), cy + r * 0.66 * math.sin(a)),
                    (cx + r * 0.98 * math.cos(a), cy + r * 0.98 * math.sin(a))], fill=col, width=w_med)
        d.polygon(reg_poly(cx, cy, r * 0.36, 6, 30), outline=col, width=w_thin)
    elif kind == "mecha":
        pts = [
            (cx, cy - r), (cx + r * 0.86, cy - r * 0.38), (cx + r * 0.62, cy + r * 0.82),
            (cx, cy + r * 0.48), (cx - r * 0.62, cy + r * 0.82), (cx - r * 0.86, cy - r * 0.38),
        ]
        d.polygon(pts, outline=col, width=w_med)
        d.polygon(reg_poly(cx, cy - r * 0.05, r * 0.44, 3, -90), fill=col2)
    elif kind == "vortex":
        for k in range(3):
            rr = r * (0.42 + 0.26 * k)
            st = k * 55
            d.arc([cx - rr, cy - rr, cx + rr, cy + rr], st, st + 230, fill=col if k % 2 == 0 else col2, width=w_med)
    elif kind == "hexcore":
        d.polygon(reg_poly(cx, cy, r * 0.95, 6, 0), outline=col, width=w_med)
        d.polygon(reg_poly(cx, cy, r * 0.56, 6, 30), outline=col2, width=w_thin)
    elif kind == "prism":
        d.polygon(reg_poly(cx, cy, r * 0.96, 4, 0), outline=col, width=w_med)
        d.polygon(reg_poly(cx, cy, r * 0.68, 4, 45), outline=col2, width=w_thin)
    elif kind == "shuriken":
        pts = []
        for k in range(8):
            rr = r if k % 2 == 0 else r * 0.34
            a = math.radians(k * 45 + 12)
            pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
        d.polygon(pts, fill=col2, outline=col)
        d.ellipse([cx - r * 0.20, cy - r * 0.20, cx + r * 0.20, cy + r * 0.20], fill=(0, 0, 0, 120), outline=col, width=w_thin)
    elif kind == "bolt":
        p = [(0.14, -1.0), (-0.54, 0.08), (-0.06, 0.08), (-0.28, 1.0), (0.58, -0.18), (0.06, -0.18)]
        d.polygon([(cx + x * r * 0.82, cy + y * r) for x, y in p], fill=col2, outline=col)
    elif kind == "sun":
        d.ellipse([cx - r * 0.52, cy - r * 0.52, cx + r * 0.52, cy + r * 0.52], outline=col, width=w_med)
        for k in range(12):
            a = math.radians(k * 30)
            r0, r1 = r * 0.62, r * (0.98 if k % 2 == 0 else 0.80)
            d.line([(cx + r0 * math.cos(a), cy + r0 * math.sin(a)),
                    (cx + r1 * math.cos(a), cy + r1 * math.sin(a))], fill=col, width=w_thin)
    elif kind == "snowflake":
        for k in range(6):
            a = math.radians(k * 60)
            x1, y1 = cx + r * math.cos(a), cy + r * math.sin(a)
            d.line([(cx, cy), (x1, y1)], fill=col, width=w_thin)
            bx, by = cx + r * 0.62 * math.cos(a), cy + r * 0.62 * math.sin(a)
            for da in (-35, 35):
                ba = math.radians(k * 60 + da)
                d.line([(bx, by), (bx + r * 0.28 * math.cos(ba), by + r * 0.28 * math.sin(ba))], fill=col2, width=w_thin)
    elif kind == "omega":
        d.ellipse([cx - r * 0.92, cy - r * 0.42, cx + r * 0.92, cy + r * 0.42], outline=col2, width=w_med)
        d.ellipse([cx - r * 0.48, cy - r * 0.48, cx + r * 0.48, cy + r * 0.48], outline=col, width=w_med)


def draw_futuristic_pattern(img: Image.Image, sk: dict, val: int) -> Image.Image:
    s = img.size[0]
    layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ld = ImageDraw.Draw(layer)
    edge = sk["edge"]
    acc = sk["accent"]
    st = sk["style"]
    rnd = random.Random(101 + val * 17)

    if st == "pcb":
        step = s / 8.0
        for i in range(1, 8):
            c_line = hexc(acc, 48 if i % 2 else 76)
            ld.line([(i * step, s * 0.12), (i * step, s * 0.88)], fill=c_line, width=SS)
            ld.line([(s * 0.12, i * step), (s * 0.88, i * step)], fill=c_line, width=SS)
        # Diagonal PCB traces with solder nodes
        traces = [
            [(s * 0.14, s * 0.24), (s * 0.28, s * 0.24), (s * 0.38, s * 0.34)],
            [(s * 0.86, s * 0.76), (s * 0.72, s * 0.76), (s * 0.62, s * 0.66)],
            [(s * 0.18, s * 0.80), (s * 0.30, s * 0.68), (s * 0.30, s * 0.54)],
            [(s * 0.82, s * 0.20), (s * 0.70, s * 0.32), (s * 0.70, s * 0.46)],
        ]
        for tr in traces:
            ld.line(tr, fill=hexc(edge, 105), width=SS * 2)
            nx, ny = tr[-1]
            ld.ellipse([nx - SS * 4, ny - SS * 4, nx + SS * 4, ny + SS * 4], outline=hexc(edge, 150), width=SS * 2)
    elif st == "mecha":
        # Brushed diagonal armor plates + hazard chevrons at top/bottom edge
        for i in range(-s, s * 2, int(s * 0.14)):
            ld.line([(i, 0), (i + s * 0.45, s)], fill=(255, 255, 255, 16), width=int(s * 0.04))
        ld.line([(s * 0.12, s * 0.50), (s * 0.88, s * 0.50)], fill=(0, 0, 0, 110), width=SS * 3)
        for k in range(6):
            x0 = s * (0.18 + k * 0.11)
            ld.polygon([(x0, s * 0.08), (x0 + s * 0.055, s * 0.08), (x0 + s * 0.03, s * 0.13), (x0 - s * 0.025, s * 0.13)],
                       fill=hexc(edge, 95 if k % 2 == 0 else 35))
    elif st == "vortex":
        neb = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        nd = ImageDraw.Draw(neb)
        nd.ellipse([s * 0.12, s * 0.12, s * 0.88, s * 0.88], fill=hexc(acc, 85))
        nd.ellipse([s * 0.26, s * 0.26, s * 0.74, s * 0.74], fill=hexc(edge, 75))
        neb = neb.filter(ImageFilter.GaussianBlur(s * 0.09))
        layer = Image.alpha_composite(layer, neb)
        ld = ImageDraw.Draw(layer)
        for rr in (0.24, 0.35, 0.44):
            ld.ellipse([s * (0.5 - rr), s * (0.5 - rr), s * (0.5 + rr), s * (0.5 + rr)], outline=hexc(edge, 62), width=SS * 2)
    elif st == "matrix":
        cols = 14
        cw = s / cols
        for ci in range(1, cols - 1):
            x = (ci + 0.5) * cw
            seg_cnt = rnd.randint(3, 6)
            for _ in range(seg_cnt):
                y0 = rnd.uniform(s * 0.12, s * 0.82)
                y1 = min(s * 0.88, y0 + rnd.uniform(s * 0.04, s * 0.12))
                a = rnd.randint(45, 130)
                ld.line([(x, y0), (x, y1)], fill=hexc(edge, a), width=SS * 2)
    elif st == "holo":
        # Iridescent cyan-pink-violet holographic diagonal bands
        holo = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        hd = ImageDraw.Draw(holo)
        bands = [("#00e5ff", 78), ("#ff4fd8", 68), ("#8c52ff", 64), ("#4dffb8", 68)]
        for k in range(-4, 9):
            off = k * s * 0.18
            col_h, alp = bands[k % len(bands)]
            hd.polygon([(off, 0), (off + s * 0.11, 0), (off + s * 0.11 + s, s), (off + s, s)], fill=hexc(col_h, alp))
        holo = holo.filter(ImageFilter.GaussianBlur(s * 0.035))
        layer = Image.alpha_composite(layer, holo)
    elif st == "carbon":
        # Carbon fiber weave + glowing crimson katana slash
        step = int(s * 0.055)
        for gy in range(0, s, step):
            for gx in range(0, s, step):
                bright = 26 if ((gx // step + gy // step) % 2 == 0) else 8
                ld.rectangle([gx, gy, gx + step - SS, gy + step - SS], fill=(255, 255, 255, bright))
        ld.line([(s * 0.14, s * 0.84), (s * 0.86, s * 0.16)], fill=hexc(edge, 135), width=SS * 3)
    elif st == "hex":
        hr = s * 0.075
        dx = hr * 1.732
        dy = hr * 1.5
        row = 0
        y = s * 0.14
        while y < s * 0.88:
            x = s * 0.14 + (dx * 0.5 if row % 2 else 0.0)
            while x < s * 0.88:
                ld.polygon(reg_poly(x, y, hr * 0.90, 6, 30), outline=hexc(edge, 52), width=SS)
                x += dx
            y += dy
            row += 1
    elif st == "fusion":
        glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        gd.ellipse([s * 0.18, s * 0.18, s * 0.82, s * 0.82], fill=hexc(acc, 95))
        gd.ellipse([s * 0.30, s * 0.30, s * 0.70, s * 0.70], fill=hexc(edge, 90))
        glow = glow.filter(ImageFilter.GaussianBlur(s * 0.08))
        layer = Image.alpha_composite(layer, glow)
    elif st == "cryo":
        for k in range(6):
            pts = [(rnd.uniform(s * 0.1, s * 0.9), rnd.uniform(s * 0.1, s * 0.9)) for _ in range(3)]
            ld.polygon(pts, fill=hexc(edge, rnd.randint(18, 42)), outline=hexc(acc, 55))
    elif st == "singularity":
        glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)
        gd.ellipse([s * 0.14, s * 0.24, s * 0.86, s * 0.76], outline=hexc(acc, 140), width=int(s * 0.05))
        gd.ellipse([s * 0.22, s * 0.22, s * 0.78, s * 0.78], outline=hexc(edge, 130), width=int(s * 0.025))
        glow = glow.filter(ImageFilter.GaussianBlur(s * 0.03))
        layer = Image.alpha_composite(layer, glow)
        ld = ImageDraw.Draw(layer)
        for _ in range(32):
            sx, sy = rnd.uniform(s * 0.1, s * 0.9), rnd.uniform(s * 0.1, s * 0.9)
            sr = rnd.uniform(1.0, 2.5) * SS
            ld.ellipse([sx - sr, sy - sr, sx + sr, sy + sr], fill=(255, 245, 220, rnd.randint(80, 190)))

    # Chamfered futuristic neon inner frame + corner brackets on EVERY face!
    pad = s * 0.085
    cut = s * 0.095
    frame_pts = [
        (pad + cut, pad), (s - pad - cut, pad), (s - pad, pad + cut), (s - pad, s - pad - cut),
        (s - pad - cut, s - pad), (pad + cut, s - pad), (pad, s - pad - cut), (pad, pad + cut),
    ]
    glow_f = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    gfd = ImageDraw.Draw(glow_f)
    gfd.polygon(frame_pts, outline=hexc(edge, 130), width=SS * 4)
    glow_f = glow_f.filter(ImageFilter.GaussianBlur(SS * 3.5))
    layer = Image.alpha_composite(layer, glow_f)
    ld = ImageDraw.Draw(layer)
    ld.polygon(frame_pts, outline=hexc(edge, 195), width=SS * 2)

    return Image.alpha_composite(img, layer)


def draw_cell(sk: dict, val: int) -> Image.Image:
    s = CELL * SS
    body = hexc(sk["body"])
    edge = hexc(sk["edge"])
    top = lerp_c(body, (255, 255, 255, 255), 0.11)
    bot = lerp_c(body, (0, 0, 0, 255), 0.18)
    gv = Image.linear_gradient("L").resize((s, s))
    gh = gv.rotate(90, resample=Image.Resampling.BILINEAR)
    grad = ImageChops.add(gv, gh, scale=2.0)
    img = Image.composite(Image.new("RGBA", (s, s), bot), Image.new("RGBA", (s, s), top), grad)

    img = draw_futuristic_pattern(img, sk, val)

    # Sci-fi watermark emblem at center
    if sk.get("emblem"):
        emb_l = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        draw_emblem(emb_l, sk["emblem"], s * 0.5, s * 0.5, s * 0.28, hexc(sk["edge"], 96), hexc(sk["accent"], 78))
        img = Image.alpha_composite(img, emb_l)

    # Outer metallic chamfer bevel
    bw = int(s * 0.042)
    bevel = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bevel)
    for b in range(bw):
        t = 1.0 - b / bw
        c = lerp_c(body, edge, 0.65 * t)
        bd.rectangle([b, b, s - 1 - b, s - 1 - b], outline=(c[0], c[1], c[2], int(170 * t)))
    img = Image.alpha_composite(img, bevel)

    # Laser-rimmed Pips at exact D_FRAC & R_FRAC with soft inner glow
    pip_c = hexc(sk["pip"])
    rim_c = hexc(sk["rim"])
    r = R_FRAC * s
    dd = D_FRAC * s
    mid = s * 0.5

    pip_glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    pgd = ImageDraw.Draw(pip_glow)
    for gx, gy in LAYOUTS[val]:
        x, y = mid + gx * dd, mid + gy * dd
        rg = r * 1.48
        pgd.ellipse([x - rg, y - rg, x + rg, y + rg], fill=(pip_c[0], pip_c[1], pip_c[2], 145))
    pip_glow = pip_glow.filter(ImageFilter.GaussianBlur(SS * 5.0))
    img = Image.alpha_composite(img, pip_glow)

    d = ImageDraw.Draw(img)
    for gx, gy in LAYOUTS[val]:
        x, y = mid + gx * dd, mid + gy * dd
        rr_outer = r * 1.16
        d.ellipse([x - rr_outer, y - rr_outer, x + rr_outer, y + rr_outer], fill=rim_c)
        d.ellipse([x - r, y - r, x + r, y + r], fill=pip_c)
        # Specular laser core highlight
        hl = r * 0.42
        d.ellipse([x - r * 0.28 - hl, y - r * 0.28 - hl, x - r * 0.28 + hl, y - r * 0.28 + hl],
                  fill=lerp_c(pip_c, (255, 255, 255, 255), 0.58))

    return img.resize((CELL, CELL), Image.Resampling.LANCZOS)


def make_atlas(sk: dict) -> tuple[Image.Image, dict[int, Image.Image]]:
    atlas = Image.new("RGBA", (CELL * 3, CELL * 2))
    faces = {}
    for val in range(1, 7):
        c = draw_cell(sk, val)
        faces[val] = c
        atlas.paste(c, (((val - 1) % 3) * CELL, ((val - 1) // 3) * CELL))
    return atlas, faces


def find_perspective_coeffs(dst_pts, src_pts):
    matrix = []
    for p1, p2 in zip(dst_pts, src_pts):
        matrix.append([p1[0], p1[1], 1, 0, 0, 0, -p2[0] * p1[0], -p2[0] * p1[1]])
        matrix.append([0, 0, 0, p1[0], p1[1], 1, -p2[1] * p1[0], -p2[1] * p1[1]])
    A = np.array(matrix, dtype=np.float64)
    B = np.array(src_pts, dtype=np.float64).reshape(8)
    res = np.linalg.solve(A, B)
    return res.tolist()


def warp_face(face_img: Image.Image, dst_quad: list[tuple[float, float]], out_size: int, brightness: float) -> Image.Image:
    fw, fh = face_img.size
    f_mod = ImageEnhance.Brightness(face_img.convert("RGB")).enhance(brightness).convert("RGBA")
    # Rounded mask so cube corners look beveled in 3D
    mask = Image.new("L", (fw, fh), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([2, 2, fw - 3, fh - 3], radius=26, fill=255)
    f_mod.putalpha(mask)
    coeffs = find_perspective_coeffs(dst_quad, [(0, 0), (fw, 0), (fw, fh), (0, fh)])
    return f_mod.transform((out_size, out_size), Image.Transform.PERSPECTIVE, coeffs, Image.Resampling.BICUBIC)


def make_3d_thumbnail(sk: dict, faces: dict[int, Image.Image]) -> Image.Image:
    """Render 3D Isometric Cube floating above a glowing sci-fi reactor pedestal (512->256 JPEG)."""
    S = 512
    edge = hexc(sk["edge"])
    acc = hexc(sk["accent"])
    body = hexc(sk["body"])

    # 1. Dark sci-fi studio background with radial neon aura
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32)
    xn = (xx - S * 0.5) / (S * 0.5)
    yn = (yy - S * 0.46) / (S * 0.5)
    rad = np.sqrt(xn ** 2 + yn ** 2)
    aura = np.exp(-(rad * 1.45) ** 2)
    bg = np.zeros((S, S, 3), dtype=np.float32)
    base_bg = np.array([6.0, 11.0, 24.0], dtype=np.float32)
    aura_col = np.array([edge[0] * 0.42 + acc[0] * 0.30, edge[1] * 0.42 + acc[1] * 0.30, edge[2] * 0.42 + acc[2] * 0.30])
    bg[:] = base_bg + aura[:, :, None] * aura_col
    canvas = Image.fromarray(np.clip(bg, 0, 255).astype(np.uint8), "RGB").convert("RGBA")

    # 2. Glowing Cyber Reactor Pedestal at bottom
    ped = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    pd = ImageDraw.Draw(ped)
    cx, py = S * 0.5, S * 0.83
    pd.ellipse([cx - 196, py - 46, cx + 196, py + 58], fill=(12, 20, 38, 255), outline=(60, 82, 118, 255), width=4)
    pd.ellipse([cx - 172, py - 38, cx + 172, py + 44], fill=(18, 28, 52, 255), outline=hexc(acc, 220), width=4)
    pd.ellipse([cx - 138, py - 28, cx + 138, py + 32], fill=(10, 18, 34, 255), outline=hexc(edge, 255), width=5)
    ped_glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    pgd = ImageDraw.Draw(ped_glow)
    pgd.ellipse([cx - 148, py - 32, cx + 148, py + 36], outline=hexc(edge, 210), width=12)
    pgd.ellipse([cx - 95, py - 18, cx + 95, py + 20], fill=hexc(edge, 115))
    ped_glow = ped_glow.filter(ImageFilter.GaussianBlur(14))
    canvas = Image.alpha_composite(canvas, ped)
    canvas = Image.alpha_composite(canvas, ped_glow)

    # 3. 3D Isometric Cube vertices (tilted hero angle like dice_cyber_neon.jpg)
    p_top = (256.0, 56.0)
    p_left = (84.0, 152.0)
    p_right = (428.0, 152.0)
    p_mid = (256.0, 252.0)
    p_bleft = (98.0, 342.0)
    p_bright = (414.0, 342.0)
    p_bot = (256.0, 438.0)

    # Under-cube core hull (fills beveled seams cleanly with glowing metallic rim)
    hull = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    hd = ImageDraw.Draw(hull)
    hull_poly = [p_top, p_right, p_bright, p_bot, p_bleft, p_left]
    hd.polygon(hull_poly, fill=lerp_c(body, edge, 0.25))
    # Outer neon aura around cube silhouette
    aura_l = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ad = ImageDraw.Draw(aura_l)
    ad.polygon(hull_poly, outline=hexc(edge, 215), width=12)
    aura_l = aura_l.filter(ImageFilter.GaussianBlur(12))
    canvas = Image.alpha_composite(canvas, aura_l)
    canvas = Image.alpha_composite(canvas, hull)

    # Inset slightly for sleek beveled metallic seams between the 3 faces
    def inset_quad(q, px=5.5):
        qx = sum(p[0] for p in q) / 4.0
        qy = sum(p[1] for p in q) / 4.0
        out = []
        for x, y in q:
            vx, vy = qx - x, qy - y
            ln = max(1e-4, math.hypot(vx, vy))
            out.append((x + vx / ln * px, y + vy / ln * px))
        return out

    q_top = inset_quad([p_top, p_right, p_mid, p_left], 5.0)
    q_left = inset_quad([p_left, p_mid, p_bot, p_bleft], 5.5)
    q_right = inset_quad([p_mid, p_right, p_bright, p_bot], 5.5)

    canvas = Image.alpha_composite(canvas, warp_face(faces[6], q_top, S, 1.12))
    canvas = Image.alpha_composite(canvas, warp_face(faces[5], q_left, S, 0.92))
    canvas = Image.alpha_composite(canvas, warp_face(faces[1], q_right, S, 0.80))

    # Crisp specular neon ridge along Y-seams of beveled cube
    seam = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sd = ImageDraw.Draw(seam)
    sd.line([p_left, p_mid, p_right], fill=hexc(edge, 210), width=4)
    sd.line([p_mid, p_bot], fill=hexc(edge, 185), width=4)
    sd.polygon(hull_poly, outline=hexc(edge, 195), width=3)
    seam_blur = seam.filter(ImageFilter.GaussianBlur(3.0))
    canvas = Image.alpha_composite(canvas, seam_blur)
    canvas = Image.alpha_composite(canvas, seam)

    return canvas.convert("RGB").resize((256, 256), Image.Resampling.LANCZOS)


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for sk in DICE_SPECS:
        atlas, faces = make_atlas(sk)
        atlas_path = os.path.join(OUT_DIR, f"atlas_{sk['id']}.png")
        thumb_path = os.path.join(OUT_DIR, f"dice_{sk['id']}.jpg")
        atlas.save(atlas_path, optimize=True)
        thumb = make_3d_thumbnail(sk, faces)
        thumb.save(thumb_path, "JPEG", quality=90, optimize=True)
        print(f"OK  {sk['id']:<20} atlas={os.path.getsize(atlas_path)//1024:>3}KB  thumb={os.path.getsize(thumb_path)//1024:>2}KB")


if __name__ == "__main__":
    main()
