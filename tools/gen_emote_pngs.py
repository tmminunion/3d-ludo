import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

OUT = Path("3d-ludo/assets/emotes")
OUT.mkdir(parents=True, exist_ok=True)
S = 256  # Render at 256x256, downsample to 128x128 for crisp AA

def radial_circle(c_inner, c_outer, radius=108, offset=(0, 0), gloss=True):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    px = img.load()
    cx, cy = S / 2 + offset[0], S / 2 + offset[1]
    hx, hy = cx - radius * 0.28, cy - radius * 0.32
    for y in range(S):
        for x in range(S):
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy)
            if d <= radius + 1.5:
                t = min(1.0, max(0.0, math.hypot(x - hx, y - hy) / (radius * 1.45)))
                r = int(c_inner[0] + (c_outer[0] - c_inner[0]) * t)
                g = int(c_inner[1] + (c_outer[1] - c_inner[1]) * t)
                b = int(c_inner[2] + (c_outer[2] - c_inner[2]) * t)
                # Edge AA + subtle dark rim
                if d > radius - 4:
                    rim = min(1.0, (d - (radius - 4)) / 4.0)
                    r = int(r * (1.0 - 0.28 * rim))
                    g = int(g * (1.0 - 0.28 * rim))
                    b = int(b * (1.0 - 0.28 * rim))
                a = 255 if d <= radius else int(255 * max(0.0, 1.0 - (d - radius) / 1.5))
                px[x, y] = (r, g, b, a)
    if gloss:
        ov = Image.new("RGBA", (S, S), (0, 0, 0, 0))
        od = ImageDraw.Draw(ov)
        od.ellipse([cx - radius * 0.60, cy - radius * 0.85, cx + radius * 0.45, cy - radius * 0.20], fill=(255, 255, 255, 78))
        ov = ov.filter(ImageFilter.GaussianBlur(7))
        img = Image.alpha_composite(img, ov)
    return img

def face_yellow():
    return radial_circle((255, 240, 110), (242, 162, 12))

def face_red():
    return radial_circle((255, 118, 92), (204, 24, 34))

def draw_heart(d, cx, cy, sz, fill):
    pts = []
    for i in range(48):
        t = (i / 48.0) * math.tau
        x = 16 * (math.sin(t) ** 3)
        y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
        pts.append((cx + x * sz / 16.0, cy + y * sz / 16.0))
    d.polygon(pts, fill=fill)

def draw_star(d, cx, cy, r_out, r_in, n, fill, outline=None):
    pts = []
    for i in range(n * 2):
        ang = -math.pi / 2 + i * math.pi / n
        r = r_out if i % 2 == 0 else r_in
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    d.polygon(pts, fill=fill, outline=outline)

def draw_arc_thick(d, box, start, end, fill, w=14):
    d.arc(box, start=start, end=end, fill=fill, width=w)

def save(name, img):
    out = img.resize((128, 128), Image.Resampling.LANCZOS)
    out.save(OUT / f"{name}.png", optimize=True)

DARK = (72, 34, 12, 255)
WHITE = (255, 255, 255, 255)
PINK = (255, 108, 138, 255)
RED = (228, 36, 52, 255)
BLUE = (58, 178, 255, 255)

# 1. grin (😁)
img = face_yellow(); d = ImageDraw.Draw(img)
draw_arc_thick(d, [62, 74, 112, 122], 195, 345, DARK, 13)
draw_arc_thick(d, [144, 74, 194, 122], 195, 345, DARK, 13)
d.rounded_rectangle([66, 136, 190, 190], radius=24, fill=WHITE, outline=DARK, width=7)
d.line([68, 163, 188, 163], fill=DARK, width=5)
for x in (96, 128, 160):
    d.line([x, 138, x, 188], fill=DARK, width=4)
save("grin", img)

# 2. laugh (😂)
img = face_yellow(); d = ImageDraw.Draw(img)
draw_arc_thick(d, [62, 74, 112, 118], 195, 345, DARK, 13)
draw_arc_thick(d, [144, 74, 194, 118], 195, 345, DARK, 13)
d.chord([64, 126, 192, 206], start=0, end=180, fill=DARK)
d.pieslice([86, 168, 170, 212], start=180, end=360, fill=PINK)
d.rectangle([72, 130, 184, 146], fill=WHITE)
# Tears
d.polygon([(52, 114), (24, 142), (48, 160)], fill=BLUE)
d.ellipse([22, 134, 56, 166], fill=BLUE)
d.polygon([(204, 114), (232, 142), (208, 160)], fill=BLUE)
d.ellipse([200, 134, 234, 166], fill=BLUE)
save("laugh", img)

# 3. rofl (🤣) - tilted laugh
save("rofl", img.rotate(-20, resample=Image.Resampling.BICUBIC))

# 4. love (😍)
img = face_yellow(); d = ImageDraw.Draw(img)
draw_heart(d, 88, 102, 30, RED)
draw_heart(d, 168, 102, 30, RED)
d.chord([72, 134, 184, 206], start=0, end=180, fill=DARK)
d.pieslice([94, 174, 162, 212], start=180, end=360, fill=PINK)
save("love", img)

# 5. party (🥳)
img = face_yellow(); d = ImageDraw.Draw(img)
# Party hat
d.polygon([(46, 86), (110, 14), (138, 72)], fill=(54, 142, 255, 255), outline=(255, 230, 90, 255), width=4)
d.line([(68, 66), (124, 48)], fill=(255, 86, 152, 255), width=10)
d.ellipse([98, 6, 122, 30], fill=(255, 224, 64, 255))
draw_arc_thick(d, [64, 90, 110, 128], 195, 345, DARK, 12)
draw_arc_thick(d, [146, 90, 192, 128], 195, 345, DARK, 12)
# Party horn
d.polygon([(134, 164), (222, 188), (212, 214), (130, 180)], fill=(255, 76, 136, 255), outline=DARK, width=4)
d.ellipse([116, 154, 144, 184], fill=DARK)
# Confetti
for cx, cy, col in [(36, 52, RED), (214, 58, (64, 224, 128, 255)), (210, 126, BLUE), (42, 168, (255, 92, 210, 255))]:
    d.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=col)
save("party", img)

# 6. cry (😭)
img = face_yellow(); d = ImageDraw.Draw(img)
# Waterfall tears
d.rounded_rectangle([68, 108, 104, 224], radius=16, fill=(76, 192, 255, 225))
d.rounded_rectangle([152, 108, 188, 224], radius=16, fill=(76, 192, 255, 225))
draw_arc_thick(d, [62, 78, 112, 118], 15, 165, DARK, 12)
draw_arc_thick(d, [144, 78, 194, 118], 15, 165, DARK, 12)
d.ellipse([92, 148, 164, 206], fill=DARK)
d.pieslice([104, 182, 152, 214], start=180, end=360, fill=PINK)
save("cry", img)

# 7. tongue (😜)
img = face_yellow(); d = ImageDraw.Draw(img)
d.ellipse([66, 78, 114, 126], fill=WHITE, outline=DARK, width=5)
d.ellipse([82, 92, 104, 114], fill=DARK)
d.line([146, 86, 186, 104], fill=DARK, width=13)
d.line([146, 122, 186, 104], fill=DARK, width=13)
d.chord([68, 134, 188, 198], start=0, end=180, fill=DARK)
d.rounded_rectangle([118, 162, 170, 222], radius=24, fill=PINK, outline=DARK, width=5)
d.line([144, 168, 144, 204], fill=(195, 58, 92, 255), width=5)
save("tongue", img)

# 8. angry (😡)
img = face_red(); d = ImageDraw.Draw(img)
d.line([58, 80, 114, 104], fill=DARK, width=15)
d.line([198, 80, 142, 104], fill=DARK, width=15)
d.ellipse([76, 104, 106, 134], fill=DARK)
d.ellipse([150, 104, 180, 134], fill=DARK)
draw_arc_thick(d, [78, 156, 178, 216], 200, 340, DARK, 14)
save("angry", img)

# 9. swear (🤬)
img = face_red(); d = ImageDraw.Draw(img)
d.line([56, 78, 114, 102], fill=DARK, width=16)
d.line([200, 78, 142, 102], fill=DARK, width=16)
d.ellipse([76, 102, 106, 132], fill=DARK)
d.ellipse([150, 102, 180, 132], fill=DARK)
d.rounded_rectangle([54, 150, 202, 198], radius=12, fill=(24, 24, 30, 255), outline=WHITE, width=4)
# Symbols inside censor bar
for cx in (82, 112, 144, 174):
    draw_star(d, cx, 174, 13, 6, 5, WHITE)
save("swear", img)

# 10. annoyed (😤)
img = face_yellow(); d = ImageDraw.Draw(img)
d.line([58, 82, 112, 102], fill=DARK, width=13)
d.line([198, 82, 144, 102], fill=DARK, width=13)
draw_arc_thick(d, [64, 98, 110, 128], 195, 345, DARK, 11)
draw_arc_thick(d, [146, 98, 192, 128], 195, 345, DARK, 11)
draw_arc_thick(d, [94, 144, 162, 182], 205, 335, DARK, 12)
# Steam puffs
for px, py, r in [(74, 176, 22), (52, 194, 26), (182, 176, 22), (204, 194, 26)]:
    d.ellipse([px - r, py - r, px + r, py + r], fill=(240, 248, 255, 230))
save("annoyed", img)

# 11. plead (🙏 / 🥺 cute pleading face)
img = face_yellow(); d = ImageDraw.Draw(img)
d.ellipse([60, 86, 118, 144], fill=DARK)
d.ellipse([138, 86, 196, 144], fill=DARK)
d.ellipse([70, 94, 96, 120], fill=WHITE)
d.ellipse([148, 94, 174, 120], fill=WHITE)
d.ellipse([96, 122, 108, 134], fill=WHITE)
d.ellipse([174, 122, 186, 134], fill=WHITE)
draw_arc_thick(d, [54, 62, 110, 96], 185, 290, DARK, 10)
draw_arc_thick(d, [146, 62, 202, 96], 250, 355, DARK, 10)
draw_arc_thick(d, [96, 166, 160, 204], 205, 335, DARK, 12)
save("plead", img)

# 12. shock (😲)
img = face_yellow(); d = ImageDraw.Draw(img)
d.ellipse([64, 84, 112, 132], fill=WHITE, outline=DARK, width=5)
d.ellipse([144, 84, 192, 132], fill=WHITE, outline=DARK, width=5)
d.ellipse([80, 100, 98, 118], fill=DARK)
d.ellipse([160, 100, 178, 118], fill=DARK)
draw_arc_thick(d, [62, 54, 114, 84], 200, 340, DARK, 10)
draw_arc_thick(d, [142, 54, 194, 84], 200, 340, DARK, 10)
d.ellipse([96, 146, 160, 212], fill=DARK)
save("shock", img)

# 13. eyeroll (🙄)
img = face_yellow(); d = ImageDraw.Draw(img)
d.ellipse([60, 76, 116, 132], fill=WHITE, outline=DARK, width=5)
d.ellipse([140, 76, 196, 132], fill=WHITE, outline=DARK, width=5)
d.ellipse([78, 82, 100, 104], fill=DARK)
d.ellipse([158, 82, 180, 104], fill=DARK)
d.line([92, 176, 164, 176], fill=DARK, width=13)
save("eyeroll", img)

# 14. like (👍)
img = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
# Cuff
d.rounded_rectangle([24, 120, 76, 216], radius=14, fill=(32, 138, 245, 255), outline=(18, 68, 140, 255), width=6)
# Hand palm + thumb
d.rounded_rectangle([72, 112, 206, 214], radius=34, fill=(255, 212, 64, 255), outline=(176, 112, 12, 255), width=7)
d.rounded_rectangle([104, 34, 152, 128], radius=24, fill=(255, 224, 88, 255), outline=(176, 112, 12, 255), width=7)
for y in (136, 162, 188):
    d.line([164, y, 202, y], fill=(176, 112, 12, 255), width=5)
save("like", img)

# 15. fire (🔥)
img = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
d.polygon([(128, 18), (186, 90), (210, 156), (178, 222), (128, 236), (78, 222), (46, 156), (72, 92)], fill=(255, 76, 22, 255))
d.ellipse([52, 106, 204, 234], fill=(255, 92, 22, 255))
d.polygon([(128, 62), (172, 128), (168, 206), (128, 226), (88, 206), (84, 128)], fill=(255, 178, 32, 255))
d.ellipse([92, 144, 164, 224], fill=(255, 238, 112, 255))
save("fire", img)

# 16. sparkle (✨)
img = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
draw_star(d, 118, 134, 92, 28, 4, (255, 222, 56, 255), outline=(224, 132, 10, 255))
draw_star(d, 192, 64, 42, 13, 4, (90, 232, 255, 255))
draw_star(d, 64, 62, 30, 9, 4, (255, 142, 220, 255))
save("sparkle", img)

# 17. boom (💥)
img = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
draw_star(d, 128, 128, 112, 58, 10, (255, 68, 28, 255))
draw_star(d, 128, 128, 82, 42, 10, (255, 176, 24, 255))
draw_star(d, 128, 128, 48, 24, 8, (255, 248, 160, 255))
save("boom", img)

# 18. rocket (🚀)
img = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
# Flame
d.polygon([(62, 194), (24, 232), (82, 214)], fill=(255, 168, 24, 255))
# Fins
d.polygon([(78, 122), (44, 152), (88, 168)], fill=RED)
d.polygon([(134, 178), (104, 212), (88, 168)], fill=RED)
# Body (diagonal)
d.polygon([(82, 174), (170, 50), (208, 46), (204, 84), (114, 196)], fill=(238, 244, 255, 255), outline=(60, 82, 120, 255), width=6)
# Nose
d.polygon([(170, 50), (212, 42), (204, 84)], fill=RED)
# Window
d.ellipse([128, 92, 168, 132], fill=(56, 198, 255, 255), outline=(42, 74, 130, 255), width=6)
save("rocket", img)

# 19. tomato (🍅)
img = radial_circle((255, 98, 72), (196, 18, 24), radius=96, offset=(0, 14))
d = ImageDraw.Draw(img)
draw_star(d, 128, 52, 46, 16, 5, (42, 186, 68, 255), outline=(22, 112, 38, 255))
d.rounded_rectangle([121, 20, 135, 52], radius=5, fill=(32, 142, 48, 255))
save("tomato", img)

# 20. bolt (⚡)
img = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
d.polygon([(148, 18), (64, 138), (124, 138), (96, 238), (194, 110), (132, 110)], fill=(255, 224, 48, 255), outline=(210, 122, 8, 255), width=7)
save("bolt", img)

# 21. flower (💐)
img = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(img)
# Leaves / stem
d.polygon([(100, 148), (156, 148), (138, 234), (118, 234)], fill=(48, 184, 84, 255))
d.ellipse([48, 122, 118, 168], fill=(42, 168, 74, 255))
d.ellipse([138, 122, 208, 168], fill=(42, 168, 74, 255))
# 3 blossoms
for cx, cy, col in [(88, 92, (255, 86, 152, 255)), (168, 92, (168, 102, 255, 255)), (128, 68, (255, 202, 48, 255))]:
    for a in range(5):
        ang = a * math.tau / 5.0
        px, py = cx + math.cos(ang) * 24, cy + math.sin(ang) * 24
        d.ellipse([px - 20, py - 20, px + 20, py + 20], fill=col)
    d.ellipse([cx - 16, cy - 16, cx + 16, cy + 16], fill=(255, 246, 182, 255))
save("flower", img)

print("Generated", len(list(OUT.glob("*.png"))), "emote PNGs, total KB:", round(sum(f.stat().st_size for f in OUT.glob("*.png")) / 1024, 1))
