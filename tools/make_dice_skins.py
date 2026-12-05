#!/usr/bin/env python3
"""Generator skin dadu Ludo 3D (atlas 3x2) -> assets/ludo/dice/atlas_<id>.png

Kontrak dengan modes/ludo/LudoBoardBuilder.gd:
  - atlas 3 kolom x 2 baris; baris 0 = sisi 1,2,3 ; baris 1 = sisi 4,5,6
  - rasio >= 1.32 -> dipakai langsung sebagai tekstur dadu (tidak digambar ulang)
  - posisi mata dadu IDENTIK dengan generator bawaan: offset d = 27.5/128 dan radius 11.2/128 dari sel,
    supaya cahaya emisi (bila ada) jatuh tepat di mata dadu.

Desain: gaya premium TAPI tidak neon. Mata dadu selalu kontras tinggi (rasio >= 4.5:1) berpinggiran tipis,
tanpa glow luar. Lambang (bintang, mahkota, petir, dst.) hanya watermark tone-on-tone di belakang mata dadu.

Pakai:  python3 tools/make_dice_skins.py [--only id] [--sheet]
"""
import argparse
import math
import os
import random
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

CELL = 256               # piksel per sisi di berkas akhir (atlas 768x512)
SS = 3                   # supersampling saat menggambar
OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "ludo", "dice")

D_FRAC = 27.5 / 128.0    # jarak mata dadu dari tengah (pecahan lebar sel)
R_FRAC = 11.2 / 128.0    # radius mata dadu (pecahan lebar sel)

LAYOUTS = {
    1: [(0, 0)],
    2: [(-1, -1), (1, 1)],
    3: [(-1, -1), (0, 0), (1, 1)],
    4: [(-1, -1), (1, -1), (-1, 1), (1, 1)],
    5: [(-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)],
    6: [(-1, -1), (1, -1), (-1, 0), (1, 0), (-1, 1), (1, 1)],
}


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def lerp(c1, c2, t):
    return tuple(int(round(c1[i] + (c2[i] - c1[i]) * t)) for i in range(4))


def lum(c):
    def ch(v):
        v = v / 255.0
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    return 0.2126 * ch(c[0]) + 0.7152 * ch(c[1]) + 0.0722 * ch(c[2])


def contrast(c1, c2):
    a, b = lum(c1), lum(c2)
    hi, lo = max(a, b), min(a, b)
    return (hi + 0.05) / (lo + 0.05)


# ----------------------------------------------------------------- lambang (watermark)
def star(cx, cy, r, pts=5, inner=0.42, rot=-90):
    out = []
    for i in range(pts * 2):
        rr = r if i % 2 == 0 else r * inner
        a = math.radians(rot + i * 180.0 / pts)
        out.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    return out


def crown(cx, cy, r):
    w, h = r * 1.5, r * 1.1
    x0, y0 = cx - w / 2, cy - h / 2
    return [
        (x0, y0 + h), (x0, y0 + h * 0.30), (x0 + w * 0.22, y0 + h * 0.58), (x0 + w * 0.50, y0),
        (x0 + w * 0.78, y0 + h * 0.58), (x0 + w, y0 + h * 0.30), (x0 + w, y0 + h),
    ]


def bolt(cx, cy, r):
    p = [(0.15, -1.0), (-0.55, 0.10), (-0.05, 0.10), (-0.30, 1.0), (0.60, -0.20), (0.05, -0.20), (0.15, -1.0)]
    return [(cx + x * r * 0.78, cy + y * r) for x, y in p]


def flame(cx, cy, r):
    p = [(0.0, -1.0), (0.45, -0.35), (0.62, 0.15), (0.40, 0.80), (0.0, 1.0), (-0.40, 0.80), (-0.62, 0.15),
         (-0.30, -0.10), (-0.18, -0.55)]
    return [(cx + x * r * 0.8, cy + y * r) for x, y in p]


def draw_emblem(layer, kind, cx, cy, r, color):
    d = ImageDraw.Draw(layer)
    if kind == "star":
        d.polygon(star(cx, cy, r), fill=color)
    elif kind == "crown":
        d.polygon(crown(cx, cy, r), fill=color)
        d.rectangle([cx - r * 0.75, cy + r * 0.62, cx + r * 0.75, cy + r * 0.80], fill=color)
    elif kind == "bolt":
        d.polygon(bolt(cx, cy, r), fill=color)
    elif kind == "flame":
        d.polygon(flame(cx, cy, r), fill=color)
    elif kind == "ring":
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=color, width=max(2, int(r * 0.16)))
        d.polygon(star(cx, cy, r * 0.5), fill=color)
    elif kind == "sakura":
        for k in range(5):
            a = math.radians(-90 + k * 72)
            px, py = cx + r * 0.52 * math.cos(a), cy + r * 0.52 * math.sin(a)
            d.ellipse([px - r * 0.40, py - r * 0.40, px + r * 0.40, py + r * 0.40], fill=color)
    elif kind == "diamond":
        d.polygon([(cx, cy - r), (cx + r * 0.72, cy), (cx, cy + r), (cx - r * 0.72, cy)], fill=color)
    elif kind == "planet":
        d.ellipse([cx - r * 0.55, cy - r * 0.55, cx + r * 0.55, cy + r * 0.55], fill=color)
        d.arc([cx - r, cy - r * 0.35, cx + r, cy + r * 0.35], 200, 340, fill=color, width=max(2, int(r * 0.12)))


# ----------------------------------------------------------------- definisi skin
SKINS = [
    dict(id="emas_garuda", title="Emas Garuda", desc="Dadu emas metalik dengan mata cokelat tua dan lambang bintang.",
         body="#c99a2e", edge="#7a5410", pip="#2b1a04", rim="#fff1c4", emblem="star", emb="#8f6a14", style="metal"),
    dict(id="perak_bulan", title="Perak Bulan", desc="Dadu perak kebiruan dengan mata biru malam dan lambang planet.",
         body="#b9c4d6", edge="#6f7d95", pip="#101c3a", rim="#ffffff", emblem="planet", emb="#7f8fa9", style="metal"),
    dict(id="hijau_pandan", title="Hijau Pandan", desc="Dadu giok hijau pandan dengan mata krem dan lambang bintang.",
         body="#2f8f5b", edge="#16553a", pip="#fdf6d8", rim="#ffffff", emblem="star", emb="#8fdcb0", style="jade"),
    dict(id="hitam_mutiara", title="Hitam Mutiara", desc="Dadu hitam pekat dengan mata putih tegas dan lambang mahkota samar.",
         body="#0e0e12", edge="#2a2a33", pip="#ffffff", rim="#ffffff", emblem="crown", emb="#5a5a6e", style="plain"),
    dict(id="jingga_permen", title="Jingga Permen", desc="Dadu krem bergaris permen jingga dengan mata cokelat tua.",
         body="#fff4e0", edge="#ffb36b", pip="#a03a00", rim="#ffffff", emblem=None, emb="#ff9a45", style="candy"),
    dict(id="nebula_ungu", title="Nebula Ungu", desc="Dadu ungu nebula bertabur bintang dengan mata lilac dan lambang bintang.",
         body="#241046", edge="#4a2a8a", pip="#f0d8ff", rim="#ffffff", emblem="star", emb="#7a58c0", style="galaxy"),
]


def draw_cell(sk, val):
    """Satu sisi dadu (CELL x CELL, RGBA)."""
    s = CELL * SS
    body, edge = hexc(sk["body"]), hexc(sk["edge"])
    img = Image.new("RGBA", (s, s), body)
    px = img.load()

    # gradasi lembut atas-kiri terang -> bawah-kanan gelap
    top, bot = lerp(body, (255, 255, 255, 255), 0.10), lerp(body, (0, 0, 0, 255), 0.10)
    gv = Image.linear_gradient("L").resize((s, s))            # atas gelap -> bawah terang
    gh = gv.rotate(90, resample=Image.BILINEAR)                # kiri -> kanan (persegi, tanpa sudut kosong)
    grad = ImageChops.add(gv, gh, scale=2.0)                   # diagonal halus tanpa artefak pojok
    img = Image.composite(Image.new("RGBA", (s, s), bot), Image.new("RGBA", (s, s), top), grad)

    d = ImageDraw.Draw(img)

    # watermark lambang (tone-on-tone, di belakang mata dadu)
    if sk["emblem"]:
        layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        alpha = 70 if sk["style"] != "metal" else 90
        col = hexc(sk["emb"], alpha)
        draw_emblem(layer, sk["emblem"], s / 2, s / 2, s * 0.30, col)
        img = Image.alpha_composite(img, layer)
        d = ImageDraw.Draw(img)

    if sk["style"] == "crystal":
        rnd = random.Random(7 + val)
        layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for _ in range(6):
            pts = [(rnd.uniform(0, s), rnd.uniform(0, s)) for _ in range(3)]
            ld.polygon(pts, fill=(255, 255, 255, rnd.randint(14, 34)))
        img = Image.alpha_composite(img, layer)
        d = ImageDraw.Draw(img)
    elif sk["style"] == "galaxy":
        rnd = random.Random(31 + val)
        for _ in range(46):
            x, y, r = rnd.uniform(0, s), rnd.uniform(0, s), rnd.uniform(1.2, 3.4) * SS
            a = rnd.randint(70, 170)
            d.ellipse([x - r, y - r, x + r, y + r], fill=(235, 230, 255, a))
        neb = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        nd = ImageDraw.Draw(neb)
        nd.ellipse([s * 0.05, s * 0.55, s * 0.75, s * 1.15], fill=(120, 90, 210, 46))
        neb = neb.filter(ImageFilter.GaussianBlur(s * 0.07))
        img = Image.alpha_composite(img, neb)
        d = ImageDraw.Draw(img)
    elif sk["style"] == "metal":
        layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for i in range(-s, s * 2, int(s * 0.16)):
            ld.line([(i, 0), (i + s * 0.5, s)], fill=(255, 255, 255, 16), width=int(s * 0.05))
        img = Image.alpha_composite(img, layer)
        d = ImageDraw.Draw(img)

    if sk["style"] == "batik":
        # parang: pita diagonal berselang-seling + titik pada pita (tone-on-tone)
        layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for k in range(-5, 8):
            off = k * s * 0.19
            ld.line([(off, 0), (off + s, s)], fill=hexc(sk["emb"], 58), width=int(s * 0.034))
            for j in range(0, 9):
                cx2, cy2 = off + j * s / 8.0 + s * 0.05, j * s / 8.0
                rr2 = s * 0.017
                ld.ellipse([cx2 - rr2, cy2 - rr2, cx2 + rr2, cy2 + rr2], fill=hexc(sk["emb"], 78))
        img = Image.alpha_composite(img, layer)
        d = ImageDraw.Draw(img)
    elif sk["style"] == "grid":
        layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        step = s / 8.0
        for i in range(1, 8):
            ld.line([(i * step, 0), (i * step, s)], fill=hexc(sk["emb"], 46), width=SS)
            ld.line([(0, i * step), (s, i * step)], fill=hexc(sk["emb"], 46), width=SS)
        for gx2 in (2, 6):
            for gy2 in (2, 6):
                ld.rectangle([gx2 * step - SS * 2, gy2 * step - SS * 2, gx2 * step + SS * 2, gy2 * step + SS * 2], fill=hexc(sk["emb"], 120))
        img = Image.alpha_composite(img, layer)
        d = ImageDraw.Draw(img)
    elif sk["style"] == "candy":
        layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for k in range(-4, 8):
            off = k * s * 0.26
            ld.polygon([(off, 0), (off + s * 0.11, 0), (off + s * 0.11 + s, s), (off + s, s)], fill=hexc(sk["emb"], 78))
        img = Image.alpha_composite(img, layer)
        d = ImageDraw.Draw(img)
    elif sk["style"] == "jade":
        rnd = random.Random(11 + val)
        layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        ld = ImageDraw.Draw(layer)
        for _ in range(7):
            x, y, rr3 = rnd.uniform(0, s), rnd.uniform(0, s), rnd.uniform(0.12, 0.28) * s
            ld.ellipse([x - rr3, y - rr3 * 0.7, x + rr3, y + rr3 * 0.7], fill=(255, 255, 255, rnd.randint(18, 34)))
        layer = layer.filter(ImageFilter.GaussianBlur(s * 0.05))
        vein = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        vd = ImageDraw.Draw(vein)
        for _ in range(3):
            pts = [(rnd.uniform(0, s), 0)]
            for t in range(1, 6):
                pts.append((pts[-1][0] + rnd.uniform(-s * 0.12, s * 0.12), t * s / 5.0))
            vd.line(pts, fill=(235, 255, 240, 40), width=int(s * 0.012))
        img = Image.alpha_composite(Image.alpha_composite(img, layer), vein)
        d = ImageDraw.Draw(img)

    # bevel tepi (tipis, agar sisi dadu tidak terlihat datar)
    bw = int(s * 0.045)
    bevel = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bevel)
    for b in range(bw):
        t = 1.0 - b / bw
        c = lerp(body, edge, 0.55 * t)
        c = (c[0], c[1], c[2], int(150 * t))
        bd.rectangle([b, b, s - 1 - b, s - 1 - b], outline=c)
    img = Image.alpha_composite(img, bevel)
    d = ImageDraw.Draw(img)

    # mata dadu: pinggiran tipis + isi kontras tinggi + kilap kecil (tanpa glow luar)
    pip, rim = hexc(sk["pip"]), hexc(sk["rim"])
    r = R_FRAC * s
    dd = D_FRAC * s
    mid = s / 2
    for gx, gy in LAYOUTS[val]:
        x, y = mid + gx * dd, mid + gy * dd
        rr = r * 1.14
        d.ellipse([x - rr, y - rr, x + rr, y + rr], fill=lerp(rim, body, 0.25))
        d.ellipse([x - r, y - r, x + r, y + r], fill=pip)
        hl = r * 0.34
        d.ellipse([x - r * 0.42 - hl, y - r * 0.42 - hl, x - r * 0.42 + hl, y - r * 0.42 + hl],
                  fill=lerp(pip, (255, 255, 255, 255), 0.30))

    return img.resize((CELL, CELL), Image.LANCZOS)


def make_atlas(sk):
    atlas = Image.new("RGBA", (CELL * 3, CELL * 2))
    for val in range(1, 7):
        c = draw_cell(sk, val)
        atlas.paste(c, (((val - 1) % 3) * CELL, ((val - 1) // 3) * CELL))
    return atlas


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", help="hanya satu id skin")
    ap.add_argument("--sheet", action="store_true", help="buat contact sheet pratinjau di /tmp-like folder (tidak dikomit)")
    ap.add_argument("--out", default=OUT_DIR)
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    made = []
    for sk in SKINS:
        if a.only and sk["id"] != a.only:
            continue
        cr = contrast(hexc(sk["pip"]), hexc(sk["body"]))
        flag = "OK " if cr >= 4.5 else "LOW"
        atlas = make_atlas(sk)
        path = os.path.join(a.out, "atlas_" + sk["id"] + ".png")
        atlas.save(path, optimize=True)
        made.append((sk, atlas))
        print("%s %-22s kontras mata/badan %.1f:1  %6d B  %s" % (flag, sk["id"], cr, os.path.getsize(path), path))
    if a.sheet and made:
        cols = 3
        rows = (len(made) + cols - 1) // cols
        tw, th = 384, 256
        sheet = Image.new("RGB", (tw * cols, th * rows), (20, 24, 40))
        for i, (_, at) in enumerate(made):
            sheet.paste(at.convert("RGB").resize((tw, th), Image.LANCZOS), ((i % cols) * tw, (i // cols) * th))
        sp = os.path.join(a.out, "..", "_preview_sheet.png")
        sheet.save(sp)
        print("pratinjau:", os.path.abspath(sp))


if __name__ == "__main__":
    sys.exit(main())
