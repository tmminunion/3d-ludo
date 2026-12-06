#!/usr/bin/env python3
"""Generate 30 high-craft 256x160 RGBA flags across 5 themes (Natural, Esport, Animal, Kopi, Metal Band)."""
import math, os
from PIL import Image, ImageDraw

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "assets", "ludo", "flags")
os.makedirs(OUT_DIR, exist_ok=True)
W, H = 512, 320  # 2x supersampling -> 256x160

def hex_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))

def grad_bg(c1, c2, diag=False):
    r1, g1, b1 = hex_rgb(c1)
    r2, g2, b2 = hex_rgb(c2)
    im = Image.new("RGBA", (W, H))
    px = im.load()
    for y in range(H):
        for x in range(W):
            t = (x / W * 0.45 + y / H * 0.55) if diag else (y / H)
            px[x, y] = (int(r1 + (r2 - r1) * t), int(g1 + (g2 - g1) * t), int(b1 + (b2 - b1) * t), 255)
    return im

def frame(d, accent, dark="#0b1120"):
    ac = hex_rgb(accent) + (255,)
    dk = hex_rgb(dark) + (220,)
    d.rectangle([0, 0, W - 1, H - 1], outline=dk, width=14)
    d.rectangle([10, 10, W - 11, H - 11], outline=ac, width=5)
    # Corner notches
    for cx, cy in [(20, 20), (W - 20, 20), (20, H - 20), (W - 20, H - 20)]:
        d.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=ac)

def star_poly(cx, cy, r_out, r_in, n=5, rot=-math.pi / 2):
    pts = []
    for i in range(n * 2):
        r = r_out if i % 2 == 0 else r_in
        a = rot + i * math.pi / n
        pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
    return pts

def shield_poly(cx, cy, rx, ry):
    return [
        (cx - rx, cy - ry * 0.75),
        (cx, cy - ry),
        (cx + rx, cy - ry * 0.75),
        (cx + rx * 0.88, cy + ry * 0.25),
        (cx, cy + ry),
        (cx - rx * 0.88, cy + ry * 0.25),
    ]

def draw_flag(fid, fn, c1, c2, accent, diag=True):
    im = grad_bg(c1, c2, diag=diag)
    d = ImageDraw.Draw(im, "RGBA")
    fn(d)
    frame(d, accent)
    out = im.resize((256, 160), Image.LANCZOS)
    out.save(os.path.join(OUT_DIR, f"{fid}.png"), "PNG", optimize=True)

# ---------------- NATURAL (6)
def f_mountain(d):
    d.ellipse([196, 42, 316, 162], fill=(255, 214, 102, 235))
    d.polygon([(50, 290), (195, 95), (340, 290)], fill=(30, 58, 95, 255))
    d.polygon([(195, 95), (156, 152), (185, 144), (205, 160), (235, 148)], fill=(241, 245, 249, 255))
    d.polygon([(190, 290), (335, 118), (470, 290)], fill=(15, 39, 72, 255))
    d.polygon([(335, 118), (298, 168), (326, 162), (346, 175), (372, 162)], fill=(226, 232, 240, 255))

def f_coral(d):
    for cx, cy, r in [(110, 80, 14), (145, 55, 9), (390, 75, 16), (360, 110, 10), (260, 62, 11)]:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=(165, 243, 252, 220), width=4)
    # Branching coral
    for pts in [
        [(256, 290), (256, 150)], [(256, 220), (185, 145)], [(256, 200), (325, 130)],
        [(185, 145), (155, 105)], [(185, 145), (205, 100)], [(325, 130), (305, 85)], [(325, 130), (365, 95)],
        [(256, 165), (235, 108)], [(256, 165), (280, 102)],
    ]:
        d.line(pts, fill=(251, 113, 133, 255), width=18, joint="curve")
    d.rectangle([16, 268, W - 16, H - 16], fill=(14, 116, 144, 210))

def f_bamboo(d):
    d.ellipse([176, 65, 336, 225], fill=(209, 250, 229, 90))
    for bx, bw in [(175, 22), (256, 26), (338, 20)]:
        for seg in range(4):
            y0, y1 = 35 + seg * 66, 94 + seg * 66
            d.rounded_rectangle([bx - bw // 2, y0, bx + bw // 2, y1], radius=6, fill=(52, 211, 153, 255))
            d.line([(bx - bw // 2 - 4, y1 + 2), (bx + bw // 2 + 4, y1 + 2)], fill=(167, 243, 208, 255), width=4)
    for lx, ly, dx, dy in [(190, 120, 48, -24), (275, 160, 56, -26), (240, 105, -52, -22), (322, 130, -48, -20)]:
        d.polygon([(lx, ly), (lx + dx // 2, ly + dy - 10), (lx + dx, ly + dy), (lx + dx // 2, ly + dy + 10)], fill=(110, 231, 183, 255))

def f_desert(d):
    d.ellipse([196, 44, 316, 164], fill=(253, 224, 71, 245))
    d.polygon([(0, 230), (140, 165), (310, 235), (512, 180), (512, 320), (0, 320)], fill=(217, 119, 6, 255))
    d.polygon([(0, 265), (190, 200), (390, 265), (512, 225), (512, 320), (0, 320)], fill=(146, 64, 14, 255))

def f_pine(d):
    for sx, sy in [(90, 62), (160, 44), (350, 52), (420, 74), (256, 40)]:
        d.polygon(star_poly(sx, sy, 10, 4, 4), fill=(254, 240, 138, 230))
    for tx, sc in [(155, 0.78), (357, 0.78), (256, 1.05)]:
        for layer in range(3):
            y_top = int(85 + layer * 48 * sc)
            y_bot = int(155 + layer * 48 * sc)
            half_w = int((42 + layer * 24) * sc)
            d.polygon([(tx, y_top), (tx - half_w, y_bot), (tx + half_w, y_bot)], fill=(16, 185, 129, 255) if sc > 1 else (5, 150, 105, 255))
        d.rectangle([tx - 12, int(250), tx + 12, 292], fill=(120, 53, 15, 255))

def f_volcano(d):
    for ex, ey, r in [(210, 70, 9), (256, 52, 12), (305, 76, 8), (235, 92, 7), (282, 95, 7)]:
        d.ellipse([ex - r, ey - r, ex + r, ey + r], fill=(251, 146, 60, 240))
    d.polygon([(80, 295), (210, 115), (302, 115), (432, 295)], fill=(30, 27, 36, 255))
    d.polygon([(210, 115), (302, 115), (282, 175), (262, 145), (242, 195), (226, 148)], fill=(249, 115, 22, 255))
    d.polygon([(224, 115), (288, 115), (268, 152), (248, 165)], fill=(253, 224, 71, 255))

# ---------------- ESPORT (6)
def f_esport_gg(d):
    d.polygon([(0, 240), (512, 60), (512, 110), (0, 290)], fill=(56, 189, 248, 55))
    d.polygon(shield_poly(256, 160, 108, 115), fill=(15, 23, 42, 245), outline=(56, 189, 248, 255), width=8)
    # Stylized geometric GG blocks
    for ox in (188, 268):
        d.arc([ox, 110, ox + 66, 210], start=35, end=330, fill=(244, 63, 94, 255) if ox > 220 else (56, 189, 248, 255), width=16)
        d.line([(ox + 34, 160), (ox + 64, 160)], fill=(244, 63, 94, 255) if ox > 220 else (56, 189, 248, 255), width=14)

def f_esport_headset(d):
    d.arc([148, 52, 364, 268], start=180, end=360, fill=(56, 189, 248, 255), width=20)
    for sx in (-1, 1):
        cx = 256 + sx * 102
        d.rounded_rectangle([cx - 26, 142, cx + 26, 236], radius=20, fill=(30, 41, 59, 255), outline=(56, 189, 248, 255), width=6)
        d.rounded_rectangle([cx - 10, 162, cx + 10, 216], radius=8, fill=(34, 211, 238, 255))
    d.line([(160, 215), (228, 248)], fill=(148, 163, 184, 255), width=8)
    d.ellipse([222, 238, 244, 260], fill=(56, 189, 248, 255))

def f_esport_gamepad(d):
    d.rounded_rectangle([126, 106, 386, 224], radius=54, fill=(30, 27, 75, 255), outline=(192, 132, 252, 255), width=7)
    # D-pad
    d.rectangle([168, 154, 216, 174], fill=(56, 189, 248, 255))
    d.rectangle([182, 140, 202, 188], fill=(56, 189, 248, 255))
    # ABXY buttons
    for bx, by, col in [(324, 142, (250, 204, 21, 255)), (346, 164, (244, 63, 94, 255)), (324, 186, (52, 211, 153, 255)), (302, 164, (56, 189, 248, 255))]:
        d.ellipse([bx - 10, by - 10, bx + 10, by + 10], fill=col)

def f_esport_mvp(d):
    d.polygon(star_poly(256, 160, 122, 102, 6, rot=0), fill=(15, 23, 42, 235), outline=(250, 204, 21, 255), width=7)
    d.polygon([(168, 208), (156, 114), (212, 158), (256, 94), (300, 158), (356, 114), (344, 208)], fill=(250, 204, 21, 255))
    d.rectangle([168, 216, 344, 234], fill=(245, 158, 11, 255))

def f_esport_clutch(d):
    d.polygon([(256, 38), (382, 160), (256, 282), (130, 160)], fill=(24, 24, 27, 235), outline=(250, 204, 21, 255), width=7)
    d.polygon([(276, 56), (192, 174), (252, 174), (228, 264), (324, 142), (262, 142)], fill=(250, 204, 21, 255))

def f_esport_ace(d):
    for x in range(40, W, 48):
        d.line([(x, 16), (x, H - 16)], fill=(16, 185, 129, 35), width=2)
    d.polygon(shield_poly(256, 160, 102, 114), fill=(6, 78, 59, 245), outline=(52, 211, 153, 255), width=7)
    d.polygon(star_poly(256, 152, 54, 22, 5), fill=(254, 240, 138, 255))

# ---------------- ANIMAL (6)
def f_panther(d):
    for i in range(3):
        d.line([(95 + i * 22, 50), (145 + i * 22, 270)], fill=(168, 85, 247, 130), width=8)
    d.polygon([(176, 95), (156, 55), (206, 78), (306, 78), (356, 55), (336, 95), (344, 185), (256, 255), (168, 185)], fill=(15, 10, 30, 255), outline=(192, 132, 252, 255), width=6)
    d.polygon([(195, 142), (240, 156), (206, 168)], fill=(250, 204, 21, 255))
    d.polygon([(317, 142), (272, 156), (306, 168)], fill=(250, 204, 21, 255))

def f_falcon(d):
    d.polygon([(256, 115), (72, 74), (112, 134), (88, 162), (165, 182), (256, 258), (347, 182), (424, 162), (400, 134), (440, 74)], fill=(56, 189, 248, 255), outline=(224, 242, 254, 255), width=5)
    d.polygon([(256, 72), (222, 128), (256, 174), (290, 128)], fill=(250, 204, 21, 255))

def f_rhino(d):
    d.polygon(shield_poly(256, 160, 110, 114), fill=(30, 41, 59, 240), outline=(251, 146, 60, 255), width=7)
    d.polygon([(175, 210), (175, 120), (256, 85), (337, 120), (337, 210), (256, 245)], fill=(100, 116, 139, 255))
    # Big horn
    d.polygon([(234, 175), (256, 56), (278, 175)], fill=(248, 250, 252, 255))
    d.ellipse([200, 142, 222, 160], fill=(251, 146, 60, 255))
    d.ellipse([290, 142, 312, 160], fill=(251, 146, 60, 255))

def f_kraken(d):
    d.ellipse([190, 56, 322, 186], fill=(236, 72, 153, 255), outline=(34, 211, 238, 255), width=6)
    for sx in (-1, 1):
        d.ellipse([256 + sx * 28 - 12, 118, 256 + sx * 28 + 12, 146], fill=(34, 211, 238, 255))
    for tx in [125, 175, 225, 287, 337, 387]:
        d.line([(256, 175), (tx, 230), (tx + (20 if tx > 256 else -20), 278)], fill=(236, 72, 153, 255), width=14, joint="curve")

def f_stag(d):
    # Antlers
    for sx in (-1, 1):
        d.line([(256 + sx * 28, 125), (256 + sx * 95, 58), (256 + sx * 126, 85)], fill=(250, 204, 21, 255), width=12, joint="curve")
        d.line([(256 + sx * 66, 88), (256 + sx * 68, 42)], fill=(250, 204, 21, 255), width=10)
        d.line([(256 + sx * 88, 72), (256 + sx * 116, 44)], fill=(250, 204, 21, 255), width=9)
    d.polygon([(216, 125), (296, 125), (282, 220), (256, 265), (230, 220)], fill=(250, 204, 21, 255))

def f_cobra(d):
    d.polygon([(256, 56), (344, 128), (324, 228), (256, 268), (188, 228), (168, 128)], fill=(22, 101, 52, 255), outline=(163, 230, 53, 255), width=7)
    d.polygon([(256, 84), (292, 145), (256, 235), (220, 145)], fill=(163, 230, 53, 255))
    d.ellipse([226, 118, 246, 134], fill=(244, 63, 94, 255))
    d.ellipse([266, 118, 286, 134], fill=(244, 63, 94, 255))

# ---------------- KOPI (6)
def f_espresso(d):
    for sx in (-40, 0, 40):
        d.line([(256 + sx, 98), (246 + sx, 68), (266 + sx, 44)], fill=(254, 243, 199, 210), width=8, joint="curve")
    d.rounded_rectangle([168, 122, 344, 236], radius=34, fill=(254, 243, 199, 255), outline=(180, 83, 9, 255), width=6)
    d.arc([328, 140, 384, 204], start=270, end=90, fill=(254, 243, 199, 255), width=14)
    d.rectangle([182, 136, 330, 162], fill=(69, 26, 3, 255))
    d.rounded_rectangle([144, 242, 368, 264], radius=10, fill=(217, 119, 6, 255))

def f_latte(d):
    d.ellipse([156, 60, 356, 260], fill=(254, 243, 199, 255), outline=(146, 64, 14, 255), width=8)
    d.ellipse([174, 78, 338, 242], fill=(161, 98, 56, 255))
    # Latte heart
    d.ellipse([212, 118, 260, 166], fill=(255, 251, 235, 255))
    d.ellipse([252, 118, 300, 166], fill=(255, 251, 235, 255))
    d.polygon([(214, 148), (298, 148), (256, 212)], fill=(255, 251, 235, 255))

def f_roast(d):
    d.ellipse([166, 56, 346, 264], fill=(92, 45, 22, 255), outline=(245, 158, 11, 255), width=8)
    d.line([(256, 66), (236, 126), (276, 194), (256, 254)], fill=(254, 243, 199, 255), width=14, joint="curve")

def f_mocha(d):
    for y0, col in [(16, (69, 26, 3, 255)), (112, (146, 64, 14, 255)), (208, (254, 215, 170, 255))]:
        d.rectangle([16, y0, W - 16, y0 + 96], fill=col)
    d.ellipse([186, 90, 326, 230], fill=(41, 20, 12, 240), outline=(251, 191, 36, 255), width=7)
    d.polygon(star_poly(256, 160, 44, 18, 6), fill=(254, 243, 199, 255))

def f_coldbrew(d):
    d.line([(295, 40), (262, 120)], fill=(15, 23, 42, 255), width=16)
    d.polygon([(180, 96), (332, 96), (308, 272), (204, 272)], fill=(254, 243, 199, 235), outline=(245, 158, 11, 255), width=6)
    d.polygon([(188, 116), (324, 116), (314, 192), (198, 192)], fill=(54, 24, 10, 255))
    d.polygon([(198, 192), (314, 192), (305, 264), (207, 264)], fill=(217, 119, 6, 255))
    for ix, iy in [(224, 134), (268, 144), (240, 196)]:
        d.rounded_rectangle([ix, iy, ix + 34, iy + 32], radius=6, fill=(224, 242, 254, 210))

def f_barista(d):
    d.polygon(shield_poly(256, 160, 108, 114), fill=(28, 25, 23, 245), outline=(245, 158, 11, 255), width=7)
    # Portafilter
    d.rounded_rectangle([188, 138, 264, 186], radius=10, fill=(245, 158, 11, 255))
    d.rounded_rectangle([258, 150, 344, 174], radius=10, fill=(254, 243, 199, 255))
    d.polygon([(208, 186), (244, 186), (226, 212)], fill=(217, 119, 6, 255))
    d.polygon(star_poly(256, 98, 28, 12, 5), fill=(251, 191, 36, 255))

# ---------------- METAL BAND (6)
def f_guitar(d):
    # Flying V electric guitar
    d.polygon([(170, 242), (246, 156), (342, 242), (304, 258), (246, 206), (208, 258)], fill=(220, 38, 38, 255), outline=(226, 232, 240, 255), width=6)
    d.line([(246, 168), (350, 52)], fill=(226, 232, 240, 255), width=16)
    d.polygon([(334, 48), (382, 36), (366, 78)], fill=(220, 38, 38, 255))

def f_amp(d):
    d.rounded_rectangle([146, 56, 366, 264], radius=14, fill=(24, 24, 27, 255), outline=(244, 63, 94, 255), width=7)
    for cx in (206, 306):
        for cy in (122, 206):
            d.ellipse([cx - 34, cy - 34, cx + 34, cy + 34], fill=(63, 63, 70, 255), outline=(161, 161, 170, 255), width=4)
            d.ellipse([cx - 12, cy - 12, cx + 12, cy + 12], fill=(244, 63, 94, 255))

def f_vinyl(d):
    d.ellipse([146, 50, 366, 270], fill=(15, 23, 42, 255), outline=(168, 85, 247, 255), width=7)
    for r in (84, 66, 48):
        d.ellipse([256 - r, 160 - r, 256 + r, 160 + r], outline=(100, 116, 139, 130), width=3)
    d.ellipse([222, 126, 290, 194], fill=(244, 63, 94, 255))
    d.ellipse([246, 150, 266, 170], fill=(15, 23, 42, 255))

def f_rock_horn(d):
    d.ellipse([148, 52, 364, 268], outline=(249, 115, 22, 255), width=10)
    # Rock-on hand silhouette
    d.rounded_rectangle([206, 150, 306, 232], radius=22, fill=(248, 250, 252, 255))
    d.rounded_rectangle([204, 72, 230, 165], radius=12, fill=(248, 250, 252, 255))
    d.rounded_rectangle([282, 72, 308, 165], radius=12, fill=(248, 250, 252, 255))
    d.rounded_rectangle([232, 130, 280, 165], radius=10, fill=(203, 213, 225, 255))

def f_metal_bolt(d):
    d.polygon([(220, 44), (146, 174), (206, 174), (182, 274), (272, 142), (212, 142)], fill=(56, 189, 248, 255))
    d.polygon([(334, 44), (260, 174), (320, 174), (296, 274), (386, 142), (326, 142)], fill=(226, 232, 240, 255))

def f_metal_spikes(d):
    for sx in (-1, 1):
        d.polygon([(256, 140), (256 + sx * 175, 76), (256 + sx * 145, 132), (256 + sx * 165, 172), (256 + sx * 96, 198), (256, 236)], fill=(203, 213, 225, 255), outline=(71, 85, 105, 255), width=5)
    d.polygon(shield_poly(256, 160, 66, 86), fill=(15, 23, 42, 255), outline=(248, 250, 252, 255), width=6)
    d.polygon(star_poly(256, 158, 36, 14, 4), fill=(244, 63, 94, 255))


SPECS = [
    # Natural (6)
    ("flag_mountain_peak",   "Alpine Peak",     "#1e3a8a", "#0f172a", "#fde047", f_mountain),
    ("flag_coral_reef",      "Coral Reef",      "#0891b2", "#0f172a", "#fb7185", f_coral),
    ("flag_bamboo_mist",     "Bamboo Mist",     "#065f46", "#022c22", "#6ee7b7", f_bamboo),
    ("flag_desert_dune",     "Desert Dune",     "#ea580c", "#451a03", "#fde047", f_desert),
    ("flag_northern_pine",   "Pine Forest",     "#064e3b", "#0f172a", "#34d399", f_pine),
    ("flag_volcano_ember",   "Volcano Ember",   "#450a0a", "#09090b", "#f97316", f_volcano),
    # Esport (6)
    ("flag_esport_gg",       "GG Victory",      "#1e1b4b", "#090d16", "#38bdf8", f_esport_gg),
    ("flag_esport_headset",  "Pro Headset",     "#0c4a6e", "#090d16", "#22d3ee", f_esport_headset),
    ("flag_esport_gamepad",  "Arena Gamepad",   "#3b0764", "#090d16", "#c084fc", f_esport_gamepad),
    ("flag_esport_mvp",      "MVP Crown",       "#1e293b", "#09090b", "#facc15", f_esport_mvp),
    ("flag_esport_clutch",   "Clutch Bolt",     "#7f1d1d", "#09090b", "#facc15", f_esport_clutch),
    ("flag_esport_ace",      "Ace Shield",      "#064e3b", "#090d16", "#34d399", f_esport_ace),
    # Animal (6)
    ("flag_panther_shadow",  "Shadow Panther",  "#3b0764", "#09090b", "#c084fc", f_panther),
    ("flag_falcon_crest",    "Sky Falcon",      "#0369a1", "#0f172a", "#38bdf8", f_falcon),
    ("flag_rhino_charge",    "Iron Rhino",      "#334155", "#0f172a", "#fb923c", f_rhino),
    ("flag_octopus_neon",    "Neon Kraken",     "#1e1b4b", "#090d16", "#ec4899", f_kraken),
    ("flag_stag_royal",      "Golden Stag",     "#065f46", "#0f172a", "#facc15", f_stag),
    ("flag_cobra_strike",    "Venom Cobra",     "#14532d", "#09090b", "#a3e635", f_cobra),
    # Kopi (6)
    ("flag_coffee_espresso", "Espresso Crema",  "#451a03", "#1c0a00", "#f59e0b", f_espresso),
    ("flag_coffee_latte",    "Latte Art",       "#78350f", "#291408", "#fde68a", f_latte),
    ("flag_coffee_roast",    "Roast Bean",      "#431407", "#1c0a00", "#f59e0b", f_roast),
    ("flag_coffee_mocha",    "Mocha Swirl",     "#451a03", "#271005", "#fbbf24", f_mocha),
    ("flag_coffee_coldbrew", "Cold Brew Ice",   "#1c1917", "#451a03", "#f59e0b", f_coldbrew),
    ("flag_coffee_barista",  "Barista Gold",    "#1c1917", "#0c0a09", "#f59e0b", f_barista),
    # Metal Band (6)
    ("flag_metal_guitar",    "Shred Guitar",    "#7f1d1d", "#09090b", "#ef4444", f_guitar),
    ("flag_metal_amp",       "Heavy Amp",       "#27272a", "#09090b", "#f43f5e", f_amp),
    ("flag_metal_vinyl",     "Thrash Vinyl",    "#3b0764", "#09090b", "#a855f7", f_vinyl),
    ("flag_metal_horn",      "Rock Salute",     "#7c2d12", "#09090b", "#f97316", f_rock_horn),
    ("flag_metal_lightning", "Power Chord",     "#1e3a8a", "#09090b", "#38bdf8", f_metal_bolt),
    ("flag_metal_spikes",    "Chrome Riff",     "#1f2937", "#09090b", "#e2e8f0", f_metal_spikes),
]

for fid, title, c1, c2, acc, fn in SPECS:
    draw_flag(fid, fn, c1, c2, acc)
print(f"Generated {len(SPECS)} themed flags OK!")
