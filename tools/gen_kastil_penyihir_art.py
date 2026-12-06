#!/usr/bin/env python3
"""Poster (600x800) & backdrop (1280x720) map Kastil Penyihir -> assets/ludo/. Butuh Pillow + numpy.

  python3 tools/gen_kastil_penyihir_art.py
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ludo")
GOLD = (255, 211, 90)
CYAN = (143, 240, 255)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def sky(w, h, stops):
    arr = np.zeros((h, w, 3), np.float32)
    ys = np.linspace(0.0, 1.0, h)
    for y_i, t in enumerate(ys):
        for k in range(len(stops) - 1):
            t0, c0 = stops[k]
            t1, c1 = stops[k + 1]
            if t0 <= t <= t1:
                arr[y_i, :, :] = lerp(c0, c1, (t - t0) / max(1e-6, t1 - t0))
                break
    return Image.fromarray(arr.astype(np.uint8))


def clouds(w, h, y0, y1, seed, col=(255, 255, 255), alpha=70):
    rnd = random.Random(seed)
    lay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    for _ in range(26):
        cx, cy = rnd.randint(-40, w + 40), rnd.randint(y0, y1)
        for _ in range(7):
            rx, ry = rnd.randint(40, 110), rnd.randint(16, 38)
            ox, oy = rnd.randint(-70, 70), rnd.randint(-10, 10)
            d.ellipse([cx + ox - rx, cy + oy - ry, cx + ox + rx, cy + oy + ry], fill=col + (alpha,))
    return lay.filter(ImageFilter.GaussianBlur(9))


def stars(img, n, seed, ymax):
    rnd = random.Random(seed)
    d = ImageDraw.Draw(img)
    for _ in range(n):
        x, y = rnd.randint(0, img.width - 1), rnd.randint(0, int(ymax))
        r = rnd.choice([1, 1, 1, 2])
        c = rnd.choice([(255, 255, 255), GOLD, CYAN])
        d.ellipse([x - r, y - r, x + r, y + r], fill=c)


def tower(d, x, base_y, w, h, roof_h, body, roof, win_col, lit):
    d.rectangle([x - w // 2, base_y - h, x + w // 2, base_y], fill=body)
    d.polygon([(x - w // 2 - 6, base_y - h), (x + w // 2 + 6, base_y - h), (x, base_y - h - roof_h)], fill=roof)
    d.rectangle([x - w // 2 - 3, base_y - h - 3, x + w // 2 + 3, base_y - h + 3], fill=GOLD)
    ww = max(5, w // 6)
    for wy in range(base_y - h + 26, base_y - 14, 44):
        d.rectangle([x - ww, wy, x + ww, wy + ww * 2], fill=win_col if lit else body)
    d.ellipse([x - 5, base_y - h - roof_h - 5, x + 5, base_y - h - roof_h + 5], fill=CYAN)


def castle(img, cx, base_y, scale, seed=3):
    s = scale
    body, roof, wcol = (40, 36, 118), (96, 70, 214), (255, 222, 130)
    lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    # bukit awan / pulau melayang
    d.polygon([(cx - 330 * s, base_y), (cx + 330 * s, base_y), (cx + 170 * s, base_y + 70 * s), (cx, base_y + 150 * s), (cx - 170 * s, base_y + 70 * s)], fill=(54, 48, 140, 255))
    d.rectangle([cx - 260 * s, base_y - 4, cx + 260 * s, base_y + 8], fill=(90, 82, 190, 255))
    for dx, w_, h_, r_ in [(-210, 56, 190, 90), (210, 56, 190, 90), (-120, 64, 250, 110), (120, 64, 250, 110), (0, 110, 330, 150)]:
        tower(d, int(cx + dx * s), int(base_y), int(w_ * s), int(h_ * s), int(r_ * s), body, roof, wcol, True)
    d.rectangle([int(cx - 140 * s), int(base_y - 120 * s), int(cx + 140 * s), int(base_y)], fill=body)
    d.pieslice([int(cx - 38 * s), int(base_y - 92 * s), int(cx + 38 * s), int(base_y + 40 * s)], 180, 360, fill=wcol)
    d.rectangle([int(cx - 38 * s), int(base_y - 28 * s), int(cx + 38 * s), int(base_y)], fill=wcol)
    img.alpha_composite(lay)
    # cahaya jendela
    gl = Image.new("RGBA", img.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(gl)
    gd.ellipse([cx - 60 * s, base_y - 70 * s, cx + 60 * s, base_y + 10 * s], fill=(255, 220, 120, 120))
    img.alpha_composite(gl.filter(ImageFilter.GaussianBlur(26)))


def crystal(img, cx, cy, size, rot_seed=1):
    lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    h = size
    w = size * 0.55
    d.polygon([(cx, cy - h), (cx + w, cy), (cx, cy + h), (cx - w, cy)], fill=CYAN + (255,))
    d.polygon([(cx, cy - h), (cx + w, cy), (cx, cy)], fill=(210, 252, 255, 255))
    d.polygon([(cx, cy + h), (cx - w, cy), (cx, cy)], fill=(96, 200, 240, 255))
    d.ellipse([cx - w * 1.15, cy - h * 0.18, cx + w * 1.15, cy + h * 0.18], outline=GOLD + (255,), width=max(2, int(size * 0.05)))
    halo = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(halo).ellipse([cx - size * 1.6, cy - size * 1.6, cx + size * 1.6, cy + size * 1.6], fill=CYAN + (110,))
    img.alpha_composite(halo.filter(ImageFilter.GaussianBlur(size * 0.7)))
    img.alpha_composite(lay)


def moon(img, cx, cy, r):
    lay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(lay)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(255, 244, 205, 255))
    d.ellipse([cx - r * 0.55, cy - r * 1.05, cx + r * 1.35, cy + r * 0.85], fill=(0, 0, 0, 0))
    glw = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(glw).ellipse([cx - r * 1.8, cy - r * 1.8, cx + r * 1.8, cy + r * 1.8], fill=(255, 235, 170, 80))
    img.alpha_composite(glw.filter(ImageFilter.GaussianBlur(r * 0.6)))
    img.alpha_composite(lay)


def sparkles(img, n, seed, box):
    rnd = random.Random(seed)
    d = ImageDraw.Draw(img)
    for _ in range(n):
        x, y = rnd.randint(box[0], box[2]), rnd.randint(box[1], box[3])
        r = rnd.randint(3, 8)
        c = rnd.choice([GOLD, CYAN, (255, 255, 255)]) + (230,)
        d.polygon([(x, y - r), (x + r * 0.28, y - r * 0.28), (x + r, y), (x + r * 0.28, y + r * 0.28), (x, y + r), (x - r * 0.28, y + r * 0.28), (x - r, y), (x - r * 0.28, y - r * 0.28)], fill=c)


def make(w, h, kind):
    stops = [(0.0, (22, 26, 96)), (0.45, (74, 58, 176)), (0.78, (170, 120, 240)), (1.0, (255, 176, 200))]
    img = sky(w, h, stops).convert("RGBA")
    stars(img, 160 if kind == "bg" else 110, 7, h * 0.55)
    img.alpha_composite(clouds(w, h, int(h * 0.62), int(h * 0.92), 11))
    if kind == "poster":
        moon(img, int(w * 0.80), int(h * 0.12), 46)
        castle(img, w // 2, int(h * 0.74), 1.05)
        crystal(img, w // 2, int(h * 0.30), 62)
        sparkles(img, 36, 5, (30, 60, w - 30, int(h * 0.7)))
        d = ImageDraw.Draw(img)
        d.rounded_rectangle([8, 8, w - 9, h - 9], radius=26, outline=GOLD + (255,), width=6)
        d.rounded_rectangle([18, 18, w - 19, h - 19], radius=20, outline=(255, 240, 180, 150), width=2)
    else:
        moon(img, int(w * 0.14), int(h * 0.16), 54)
        castle(img, int(w * 0.62), int(h * 0.80), 1.15)
        crystal(img, int(w * 0.62), int(h * 0.33), 56)
        castle(img, int(w * 0.20), int(h * 0.90), 0.40)
        sparkles(img, 60, 9, (20, 30, w - 20, int(h * 0.8)))
    img.alpha_composite(clouds(w, h, int(h * 0.88), h, 21, alpha=90))
    return img.convert("RGB")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    make(600, 800, "poster").save(os.path.join(OUT, "poster_kastil_penyihir.jpg"), quality=88)
    make(1280, 720, "bg").save(os.path.join(OUT, "bg_kastil_penyihir.jpg"), quality=86)
    print("OK: poster_kastil_penyihir.jpg & bg_kastil_penyihir.jpg ->", os.path.normpath(OUT))
