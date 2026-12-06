#!/usr/bin/env python3
"""Poster (600x800) & backdrop (1280x720) map Hutan Naga Kayangan -> assets/ludo/. Butuh Pillow + numpy.

  python3 tools/gen_hutan_naga_art.py
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gen_kastil_penyihir_art import GOLD, OUT, clouds, lerp, sky, sparkles  # noqa: E402

EMERALD = (46, 200, 140)
GLOW = (125, 255, 176)


def fireflies(img, n, seed, box):
    rnd = random.Random(seed)
    lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for _ in range(n):
        x, y = rnd.randint(box[0], box[2]), rnd.randint(box[1], box[3])
        r = rnd.randint(3, 7)
        d.ellipse([x - r, y - r, x + r, y + r], fill=rnd.choice([GLOW, GOLD, (200, 255, 220)]) + (235,))
    img.alpha_composite(lay.filter(ImageFilter.GaussianBlur(5)))
    img.alpha_composite(lay)


def tree(img, cx, base_y, height, spread, seed):
    rnd = random.Random(seed)
    lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    trunk, canopy, canopy_hi = (38, 28, 22, 255), (12, 66, 60, 255), (24, 110, 90, 255)
    top_y = base_y - height * 0.74
    tw = height * 0.075
    d.polygon([(cx - tw * 0.8, top_y), (cx + tw * 0.8, top_y), (cx + tw * 1.5, base_y - height * 0.2), (cx + tw * 2.2, base_y), (cx - tw * 2.2, base_y), (cx - tw * 1.5, base_y - height * 0.2)], fill=trunk)
    for side in (-1, 1):  # akar melengkung
        for k in range(3):
            ex = cx + side * (tw * 2.6 + k * tw * 1.7)
            d.polygon([(cx + side * tw * 1.2, base_y - height * 0.14 - k * 12), (ex, base_y + 6), (cx + side * tw * 2.0, base_y + 6)], fill=trunk)
    for hi, col in ((0, canopy), (1, canopy_hi)):
        for _ in range(8):
            ox = rnd.uniform(-spread, spread)
            oy = rnd.uniform(-spread * 0.34, spread * 0.30) - (spread * 0.12 if hi else 0)
            r = rnd.uniform(spread * 0.34, spread * 0.52) * (0.62 if hi else 1.0)
            d.ellipse([cx + ox - r, top_y + oy - r * 0.72, cx + ox + r, top_y + oy + r * 0.72], fill=col)
    img.alpha_composite(lay)
    return top_y


def lanterns(img, pts):
    lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for x, y, r in pts:
        d.line([(x, y - r * 5), (x, y)], fill=(40, 30, 24, 255), width=2)
        d.ellipse([x - r, y - r * 1.3, x + r, y + r * 1.3], fill=(255, 236, 150, 255))
    img.alpha_composite(lay.filter(ImageFilter.GaussianBlur(10)))
    img.alpha_composite(lay)


def dragon(img, x0, x1, ymid, amp, freq, w0, phase=0.0):
    pts = []
    n = 90
    for i in range(n + 1):
        t = i / n
        pts.append((x0 + (x1 - x0) * t, ymid + amp * math.sin(2 * math.pi * freq * t + phase) * (0.55 + 0.45 * t)))
    lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for i, (x, y) in enumerate(pts):  # dari kepala (i=0) ke ekor
        t = i / n
        r = w0 * (1.0 - 0.86 * t) + 3
        col = lerp((36, 170, 120), (20, 110, 110), t) + (255,)
        d.ellipse([x - r, y - r, x + r, y + r], fill=col)
        d.ellipse([x - r * 0.55, y - r * 0.05, x + r * 0.55, y + r * 0.85], fill=lerp((190, 245, 200), (120, 200, 190), t) + (255,))
        if i % 5 == 2 and i < n - 8:
            d.polygon([(x - r * 0.35, y - r), (x + r * 0.35, y - r), (x, y - r * 1.9)], fill=GOLD + (255,))
    hx, hy = pts[0]
    hr = w0 * 1.15
    d.ellipse([hx - hr, hy - hr * 0.8, hx + hr, hy + hr * 0.8], fill=(36, 170, 120, 255))
    d.polygon([(hx + hr * 0.8, hy - hr * 0.25), (hx + hr * 2.0, hy + hr * 0.15), (hx + hr * 0.8, hy + hr * 0.6)], fill=(190, 245, 200, 255))
    for sgn in (-1, 1):
        d.polygon([(hx - hr * 0.1 * sgn, hy - hr * 0.7), (hx - hr * 0.7, hy - hr * 1.9), (hx - hr * 0.25, hy - hr * 0.6)], fill=GOLD + (255,))
    d.ellipse([hx + hr * 0.15, hy - hr * 0.35, hx + hr * 0.55, hy + hr * 0.05], fill=GLOW + (255,))
    halo = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse([hx - hr * 2.5, hy - hr * 2.5, hx + hr * 2.5, hy + hr * 2.5], fill=GLOW + (70,))
    img.alpha_composite(halo.filter(ImageFilter.GaussianBlur(hr)))
    img.alpha_composite(lay)


def make(w, h, kind):
    stops = [(0.0, (10, 52, 76)), (0.45, (30, 130, 130)), (0.80, (126, 232, 190)), (1.0, (255, 226, 150))]
    img = sky(w, h, stops).convert("RGBA")
    rnd = random.Random(4)
    d = ImageDraw.Draw(img)
    for _ in range(70):  # bintang redup di langit atas
        x, y = rnd.randint(0, w - 1), rnd.randint(0, int(h * 0.35))
        d.ellipse([x - 1, y - 1, x + 1, y + 1], fill=(220, 255, 240))
    img.alpha_composite(clouds(w, h, int(h * 0.55), int(h * 0.80), 13, col=(210, 255, 235), alpha=55))
    if kind == "poster":
        top = tree(img, int(w * 0.24), int(h * 0.90), h * 0.80, 150, 2)
        tree(img, int(w * 0.80), int(h * 0.92), h * 0.64, 120, 5)
        dragon(img, int(w * 0.62), int(w * 0.10), int(h * 0.38), 68, 1.6, 30, 0.4)
        lanterns(img, [(int(w * 0.46), int(h * 0.60), 11), (int(w * 0.62), int(h * 0.68), 9), (int(w * 0.14), int(h * 0.56), 8), (int(w * 0.90), int(h * 0.52), 8)])
        fireflies(img, 46, 8, (20, int(h * 0.15), w - 20, int(h * 0.85)))
        d = ImageDraw.Draw(img)
        d.rounded_rectangle([8, 8, w - 9, h - 9], radius=26, outline=GOLD + (255,), width=6)
        d.rounded_rectangle([18, 18, w - 19, h - 19], radius=20, outline=(255, 240, 180, 150), width=2)
    else:
        tree(img, int(w * 0.16), int(h * 0.96), h * 0.95, 220, 2)
        tree(img, int(w * 0.84), int(h * 0.98), h * 0.80, 190, 5)
        tree(img, int(w * 0.50), int(h * 0.90), h * 0.42, 130, 7)
        dragon(img, int(w * 0.78), int(w * 0.24), int(h * 0.34), 78, 1.8, 34, 0.2)
        lanterns(img, [(int(w * 0.32), int(h * 0.62), 12), (int(w * 0.46), int(h * 0.70), 10), (int(w * 0.66), int(h * 0.64), 12), (int(w * 0.92), int(h * 0.56), 9), (int(w * 0.08), int(h * 0.52), 9)])
        fireflies(img, 90, 9, (20, int(h * 0.12), w - 20, int(h * 0.88)))
    floor_y = int(h * (0.905 if kind == "poster" else 0.955))
    fl = Image.new("RGBA", img.size, (0, 0, 0, 0))
    fd = ImageDraw.Draw(fl)
    for yy in range(floor_y, h):
        t = (yy - floor_y) / max(1, h - floor_y)
        fd.line([(0, yy), (w, yy)], fill=lerp((34, 52, 40), (12, 30, 26), t) + (255,))
    fd.line([(0, floor_y), (w, floor_y)], fill=GLOW + (160,), width=2)
    img.alpha_composite(fl)
    mist = clouds(w, h, int(h * 0.90), h + 20, 21, col=(190, 250, 215), alpha=45)
    img.alpha_composite(mist)
    return img.convert("RGB")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    make(600, 800, "poster").save(os.path.join(OUT, "poster_hutan_naga.jpg"), quality=88)
    make(1280, 720, "bg").save(os.path.join(OUT, "bg_hutan_naga.jpg"), quality=86)
    print("OK: poster_hutan_naga.jpg & bg_hutan_naga.jpg ->", os.path.normpath(OUT))
