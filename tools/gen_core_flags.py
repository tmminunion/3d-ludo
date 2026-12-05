import math
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path("3d-ludo/assets/ludo/flags")
OUT.mkdir(parents=True, exist_ok=True)
W, H = 512, 320  # Render 2x, downsample to 256x160 for crisp AA

def hex_rgb(s):
    s = s.lstrip("#")
    return tuple(int(s[i:i+2], 16) for i in (0, 2, 4))

def grad_bg(c1, c2, vertical=True):
    r1, g1, b1 = hex_rgb(c1)
    r2, g2, b2 = hex_rgb(c2)
    img = Image.new("RGBA", (W, H), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    steps = H if vertical else W
    for i in range(steps):
        t = i / max(1, steps - 1)
        col = (int(r1 + (r2 - r1) * t), int(g1 + (g2 - g1) * t), int(b1 + (b2 - b1) * t), 255)
        if vertical:
            d.line([(0, i), (W, i)], fill=col)
        else:
            d.line([(i, 0), (i, H)], fill=col)
    return img

def draw_star(d, cx, cy, r_out, r_in, n, fill, outline=None, w=3):
    pts = []
    for i in range(n * 2):
        ang = -math.pi / 2 + i * math.pi / n
        r = r_out if i % 2 == 0 else r_in
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r))
    d.polygon(pts, fill=fill)
    if outline:
        d.line(pts + [pts[0]], fill=outline, width=w)

def draw_poly(d, cx, cy, r, n, rot, fill, outline=None, w=4):
    pts = [(cx + math.cos(rot + i * math.tau / n) * r, cy + math.sin(rot + i * math.tau / n) * r) for i in range(n)]
    d.polygon(pts, fill=fill)
    if outline:
        d.line(pts + [pts[0]], fill=outline, width=w)

def add_border(d, col, w=10):
    d.rectangle([w//2, w//2, W - 1 - w//2, H - 1 - w//2], outline=col, width=w)

def add_bg_pattern(d, pat, col):
    c = (*hex_rgb(col), 70)
    if pat == "diag":
        for x in range(-H, W + H, 44):
            d.line([(x, 0), (x + H, H)], fill=c, width=12)
    elif pat == "stripes":
        for y in range(0, H, 40):
            d.rectangle([0, y, W, y + 18], fill=c)
    elif pat == "rays":
        cx, cy = W // 2, H // 2
        for i in range(12):
            a1 = i * math.tau / 12
            a2 = a1 + math.tau / 24
            d.polygon([(cx, cy), (cx + math.cos(a1)*420, cy + math.sin(a1)*420), (cx + math.cos(a2)*420, cy + math.sin(a2)*420)], fill=c)
    elif pat == "grid":
        for x in range(0, W, 36):
            d.line([(x, 0), (x, H)], fill=c, width=3)
        for y in range(0, H, 36):
            d.line([(0, y), (W, y)], fill=c, width=3)
    elif pat == "chevron":
        for x in range(-80, W + 80, 64):
            d.line([(x, 0), (x + 80, H // 2), (x, H)], fill=c, width=12)
    elif pat == "split_h":
        d.rectangle([0, H // 2, W, H], fill=(*hex_rgb(col), 255))
    elif pat == "cross":
        d.rectangle([W//2 - 28, 0, W//2 + 28, H], fill=(*hex_rgb(col), 235))
        d.rectangle([0, H//2 - 28, W, H//2 + 28], fill=(*hex_rgb(col), 235))
    elif pat == "nordic":
        d.rectangle([W//3 - 26, 0, W//3 + 26, H], fill=(*hex_rgb(col), 240))
        d.rectangle([0, H//2 - 26, W, H//2 + 26], fill=(*hex_rgb(col), 240))
    elif pat == "checker":
        sq = 40
        for y in range(0, H, sq):
            for x in range(0, W, sq):
                if ((x // sq) + (y // sq)) % 2 == 0:
                    d.rectangle([x, y, x + sq, y + sq], fill=(*hex_rgb(col), 240))

def draw_emblem(d, emb, acc, hi):
    cx, cy = W // 2, H // 2
    ac = (*hex_rgb(acc), 255)
    hc = (*hex_rgb(hi), 255)
    dk = (12, 18, 34, 230)
    if emb == "garuda":
        # Stylized winged crest + shield
        for s in (-1, 1):
            d.polygon([(cx + s*22, cy - 10), (cx + s*142, cy - 66), (cx + s*126, cy - 18), (cx + s*148, cy + 8), (cx + s*104, cy + 44), (cx + s*22, cy + 28)], fill=ac, outline=hc)
        draw_poly(d, cx, cy + 4, 52, 6, math.pi/6, dk, ac, 6)
        draw_star(d, cx, cy + 4, 34, 15, 5, hc)
    elif emb == "crown":
        d.polygon([(cx-92, cy+52), (cx-108, cy-44), (cx-48, cy+6), (cx, cy-74), (cx+48, cy+6), (cx+108, cy-44), (cx+92, cy+52)], fill=ac, outline=hc)
        d.rectangle([cx-92, cy+54, cx+92, cy+76], fill=hc)
        for ox, oy in [(-108, -48), (0, -78), (108, -48)]:
            d.ellipse([cx+ox-12, cy+oy-12, cx+ox+12, cy+oy+12], fill=hc)
    elif emb == "star8":
        draw_star(d, cx, cy, 98, 42, 8, ac, hc, 5)
        d.ellipse([cx-28, cy-28, cx+28, cy+28], fill=hc)
    elif emb == "star5":
        draw_star(d, cx, cy, 94, 40, 5, ac, hc, 5)
    elif emb == "shield":
        pts = [(cx, cy-88), (cx+78, cy-58), (cx+68, cy+24), (cx, cy+92), (cx-68, cy+24), (cx-78, cy-58)]
        d.polygon(pts, fill=ac)
        d.line(pts + [pts[0]], fill=hc, width=7)
        draw_star(d, cx, cy, 38, 17, 5, dk)
    elif emb == "bolt":
        pts = [(cx+22, cy-96), (cx-58, cy+10), (cx-4, cy+10), (cx-28, cy+98), (cx+62, cy-14), (cx+6, cy-14)]
        d.polygon(pts, fill=ac)
        d.line(pts + [pts[0]], fill=hc, width=6)
    elif emb == "hex":
        draw_poly(d, cx, cy, 92, 6, 0, dk, ac, 10)
        draw_poly(d, cx, cy, 56, 6, 0, ac, hc, 5)
        d.ellipse([cx-20, cy-20, cx+20, cy+20], fill=hc)
    elif emb == "crescent":
        d.ellipse([cx-78, cy-78, cx+78, cy+78], fill=ac)
        d.ellipse([cx-42, cy-78, cx+102, cy+78], fill=dk)
        draw_star(d, cx+36, cy-12, 34, 15, 5, hc)
    elif emb == "lotus":
        for a in range(8):
            ang = a * math.tau / 8
            px, py = cx + math.cos(ang)*50, cy + math.sin(ang)*50
            d.ellipse([px-30, py-30, px+30, py+30], fill=ac)
        d.ellipse([cx-36, cy-36, cx+36, cy+36], fill=hc)
    elif emb == "flame":
        d.polygon([(cx, cy-98), (cx+58, cy-20), (cx+72, cy+46), (cx, cy+94), (cx-72, cy+46), (cx-58, cy-20)], fill=ac)
        d.polygon([(cx, cy-46), (cx+34, cy+14), (cx, cy+76), (cx-34, cy+14)], fill=hc)
    elif emb == "wave":
        d.ellipse([cx-84, cy-84, cx+84, cy+84], fill=dk, outline=ac, width=8)
        for dy in (-32, 0, 32):
            pts = [(cx - 66 + i*11, cy + dy + math.sin(i*0.9)*14) for i in range(13)]
            d.line(pts, fill=hc if dy == 0 else ac, width=10)
    elif emb == "diamond":
        pts = [(cx, cy-96), (cx+138, cy), (cx, cy+96), (cx-138, cy)]
        d.polygon(pts, fill=ac)
        d.line(pts + [pts[0]], fill=hc, width=6)
        d.ellipse([cx-44, cy-44, cx+44, cy+44], fill=dk, outline=hc, width=5)
    elif emb == "sun":
        draw_star(d, cx, cy, 102, 62, 16, ac)
        d.ellipse([cx-54, cy-54, cx+54, cy+54], fill=hc)
    elif emb == "snowflake":
        for a in range(6):
            ang = a * math.tau / 6
            x2, y2 = cx + math.cos(ang)*88, cy + math.sin(ang)*88
            d.line([(cx, cy), (x2, y2)], fill=hc, width=10)
            mx, my = cx + math.cos(ang)*56, cy + math.sin(ang)*56
            for s in (-0.6, 0.6):
                d.line([(mx, my), (mx + math.cos(ang+s)*26, my + math.sin(ang+s)*26)], fill=ac, width=6)
        d.ellipse([cx-18, cy-18, cx+18, cy+18], fill=ac)
    elif emb == "dice6":
        d.rounded_rectangle([cx-74, cy-74, cx+74, cy+74], radius=22, fill=ac, outline=hc, width=7)
        for px in (-38, 38):
            for py in (-42, 0, 42):
                d.ellipse([cx+px-13, cy+py-13, cx+px+13, cy+py+13], fill=dk)
    elif emb == "cup":
        d.polygon([(cx-64, cy-70), (cx+64, cy-70), (cx+42, cy+14), (cx-42, cy+14)], fill=ac, outline=hc)
        d.rectangle([cx-14, cy+14, cx+14, cy+58], fill=ac)
        d.rounded_rectangle([cx-52, cy+54, cx+52, cy+78], radius=8, fill=hc)
        d.arc([cx-96, cy-58, cx-48, cy+2], 90, 270, fill=hc, width=9)
        d.arc([cx+48, cy-58, cx+96, cy+2], 270, 90, fill=hc, width=9)
    elif emb == "skull":
        d.line([(cx-82, cy-58), (cx+82, cy+58)], fill=hc, width=16)
        d.line([(cx+82, cy-58), (cx-82, cy+58)], fill=hc, width=16)
        d.ellipse([cx-54, cy-64, cx+54, cy+38], fill=ac, outline=dk, width=5)
        d.rounded_rectangle([cx-30, cy+20, cx+30, cy+58], radius=10, fill=ac)
        d.ellipse([cx-30, cy-26, cx-8, cy-2], fill=dk)
        d.ellipse([cx+8, cy-26, cx+30, cy-2], fill=dk)
    elif emb == "sword":
        # Crossed blades / keris
        for s in (-1, 1):
            d.line([(cx - s*76, cy + 72), (cx + s*76, cy - 72)], fill=hc, width=16)
            d.line([(cx - s*58, cy + 32), (cx - s*28, cy + 62)], fill=ac, width=12)
        draw_poly(d, cx, cy, 34, 4, 0, ac, hc, 5)
    elif emb == "ring_sun":
        d.ellipse([cx-78, cy-78, cx+78, cy+78], fill=ac, outline=hc, width=8)
    elif emb == "taegeuk":
        d.pieslice([cx-74, cy-74, cx+74, cy+74], 180, 360, fill=ac)
        d.pieslice([cx-74, cy-74, cx+74, cy+74], 0, 180, fill=hc)
        d.ellipse([cx-74, cy-37, cx, cy+37], fill=ac)
        d.ellipse([cx, cy-37, cx+74, cy+37], fill=hc)
    elif emb == "spiral":
        for i in range(6):
            ang = i * math.tau / 6
            pts = []
            for k in range(1, 12):
                r = k * 8.5
                a = ang + k * 0.28
                pts.append((cx + math.cos(a)*r, cy + math.sin(a)*r))
            d.line(pts, fill=ac if i % 2 == 0 else hc, width=8)
        d.ellipse([cx-20, cy-20, cx+20, cy+20], fill=hc)
    elif emb == "temple":
        # Tiered Candi / Stupa silhouette
        for lvl, (w, y, h) in enumerate([(170, cy+52, 26), (130, cy+24, 28), (92, cy-4, 28), (54, cy-34, 30)]):
            d.rectangle([cx-w//2, y, cx+w//2, y+h], fill=ac if lvl % 2 == 0 else hc, outline=dk, width=3)
        d.polygon([(cx, cy-92), (cx+22, cy-34), (cx-22, cy-34)], fill=hc)

# 50 curated core flags: (id, title, bg1, bg2, pat, pat_col, emb, acc, hi, pole)
SPECS = [
    # 1. Nusantara & Indonesia (10)
    ("flag_merah_putih", "Merah Putih", "#d91628", "#b30c1c", "split_h", "#f8fafc", "star5", "#ffd236", "#fff6c2", "#ffd236"),
    ("flag_garuda_emas", "Garuda Emas", "#7a0c18", "#2c060c", "rays", "#ff9e22", "garuda", "#ffcc29", "#fff2a8", "#ffcc29"),
    ("flag_batik_parang", "Batik Parang", "#4a250e", "#241106", "diag", "#d99438", "diamond", "#f2b84b", "#fff0c2", "#e8a838"),
    ("flag_keris_sakti", "Keris Sakti", "#1c1230", "#0b0718", "chevron", "#a855f7", "sword", "#ffd236", "#f8fafc", "#ffd236"),
    ("flag_wayang_emas", "Wayang Emas", "#3b1d0a", "#170a03", "rays", "#f59e0b", "crown", "#ffbe18", "#fff3b0", "#ffbe18"),
    ("flag_candi_borobudur", "Candi Nusantara", "#134e4a", "#072624", "stripes", "#2dd4bf", "temple", "#f5c542", "#fef08a", "#f5c542"),
    ("flag_komodo_flame", "Komodo Api", "#7c1d10", "#290804", "diag", "#fb923c", "flame", "#ff5722", "#ffe066", "#ff7822"),
    ("flag_elang_jawa", "Elang Jawa", "#0c2d48", "#051424", "chevron", "#38bdf8", "garuda", "#f8fafc", "#38e8ff", "#38e8ff"),
    ("flag_majapahit", "Surya Majapahit", "#b91c1c", "#7f1d1d", "stripes", "#f8fafc", "sun", "#ffd236", "#fff7cc", "#ffd236"),
    ("flag_bhinneka", "Bintang Nusantara", "#0f2e59", "#081730", "rays", "#22d3ee", "star8", "#ffd236", "#ffffff", "#ffd236"),

    # 2. Esport & Cyber Neon (10)
    ("flag_cyber_pulse", "Cyber Pulse", "#06152b", "#0d2b52", "grid", "#22d3ee", "hex", "#00f0ff", "#e0ffff", "#00f0ff"),
    ("flag_neon_hex", "Neon Hex", "#1f0836", "#0b041a", "grid", "#e879f9", "hex", "#f43f5e", "#38bdf8", "#e879f9"),
    ("flag_quantum_core", "Quantum Core", "#04222e", "#083d4f", "rays", "#2dd4bf", "spiral", "#00f5d4", "#ffffff", "#00f5d4"),
    ("flag_hyper_bolt", "Hyper Bolt", "#121036", "#231966", "diag", "#6366f1", "bolt", "#facc15", "#ffffff", "#facc15"),
    ("flag_laser_grid", "Laser Grid", "#2b0618", "#0d0312", "grid", "#ff2a85", "star8", "#ff2a85", "#00f0ff", "#ff2a85"),
    ("flag_plasma_wing", "Plasma Wing", "#091836", "#1a104a", "chevron", "#38bdf8", "garuda", "#38e8ff", "#c084fc", "#38e8ff"),
    ("flag_glitch_nova", "Glitch Nova", "#0f172a", "#1e293b", "stripes", "#22d3ee", "star5", "#f43f5e", "#22d3ee", "#22d3ee"),
    ("flag_synth_sunset", "Synth Sunset", "#6b126e", "#f97316", "stripes", "#fde047", "sun", "#ff2e93", "#fde047", "#ff62b0"),
    ("flag_volt_circuit", "Volt Circuit", "#052e16", "#0a1f14", "grid", "#4ade80", "bolt", "#4ade80", "#ecfccb", "#4ade80"),
    ("flag_omega_shield", "Omega Shield", "#0c1933", "#1e3a8a", "chevron", "#60a5fa", "shield", "#38bdf8", "#ffffff", "#38bdf8"),

    # 3. Royal & Mythic Crest (10)
    ("flag_emperor_crown", "Emperor Crown", "#2e0b4f", "#140424", "rays", "#c084fc", "crown", "#ffd236", "#fff4b8", "#ffd236"),
    ("flag_phoenix_crest", "Phoenix Crest", "#7f1d1d", "#ea580c", "rays", "#facc15", "garuda", "#fde047", "#ffffff", "#facc15"),
    ("flag_dragon_fang", "Dragon Fang", "#1a0508", "#4c0519", "diag", "#e11d48", "flame", "#ff2a38", "#ffd236", "#ff2a38"),
    ("flag_valkyrie_wing", "Valkyrie Wing", "#1e293b", "#0f172a", "chevron", "#94a3b8", "garuda", "#e2e8f0", "#38bdf8", "#e2e8f0"),
    ("flag_titan_shield", "Titan Shield", "#1e3a5f", "#0b192c", "diag", "#fbbf24", "shield", "#f59e0b", "#fef3c7", "#f59e0b"),
    ("flag_knight_cross", "Knight Cross", "#991b1b", "#450a0a", "cross", "#f8fafc", "shield", "#ffd236", "#ffffff", "#ffd236"),
    ("flag_sultan_crescent", "Sultan Crescent", "#064e3b", "#022c22", "rays", "#34d399", "crescent", "#ffd236", "#fef9c3", "#ffd236"),
    ("flag_samurai_mon", "Samurai Mon", "#18181b", "#3f0c14", "stripes", "#dc2626", "sword", "#f8fafc", "#ef4444", "#ef4444"),
    ("flag_spartan_helm", "Spartan Crest", "#7c1111", "#3b0707", "chevron", "#f59e0b", "shield", "#fbbf24", "#ffffff", "#fbbf24"),
    ("flag_golden_lotus", "Golden Lotus", "#4c1d95", "#1e1b4b", "rays", "#a78bfa", "lotus", "#fbbf24", "#fef08a", "#fbbf24"),

    # 4. Elemental & Cosmic (10)
    ("flag_solar_flare", "Solar Flare", "#9a3412", "#431407", "rays", "#fb923c", "sun", "#ffbe18", "#fffbeb", "#ffbe18"),
    ("flag_lunar_eclipse", "Lunar Eclipse", "#0f172a", "#1e1b4b", "grid", "#818cf8", "crescent", "#e2e8f0", "#38bdf8", "#c7d2fe"),
    ("flag_aurora_sky", "Aurora Sky", "#064e3b", "#3b0764", "diag", "#2dd4bf", "star8", "#34d399", "#e879f9", "#2dd4bf"),
    ("flag_frost_crystal", "Frost Crystal", "#0369a1", "#0c4a6e", "rays", "#7dd3fc", "snowflake", "#bae6fd", "#ffffff", "#7dd3fc"),
    ("flag_inferno_lava", "Inferno Lava", "#450a0a", "#1c0404", "chevron", "#ef4444", "flame", "#ff4500", "#fde047", "#ff4500"),
    ("flag_tsunami_wave", "Tsunami Wave", "#0c4a6e", "#082f49", "stripes", "#38bdf8", "wave", "#38bdf8", "#e0f2fe", "#38bdf8"),
    ("flag_emerald_leaf", "Emerald Leaf", "#14532d", "#052e16", "diag", "#4ade80", "lotus", "#22c55e", "#bbf7d0", "#4ade80"),
    ("flag_galaxy_spiral", "Galaxy Spiral", "#1e1042", "#090418", "rays", "#a855f7", "spiral", "#c084fc", "#38bdf8", "#c084fc"),
    ("flag_thunder_storm", "Thunder Storm", "#1e293b", "#0f172a", "diag", "#38bdf8", "bolt", "#38bdf8", "#fde047", "#38bdf8"),
    ("flag_sakura_bloom", "Sakura Bloom", "#831843", "#4c0519", "rays", "#f472b6", "lotus", "#f9a8d4", "#ffffff", "#f9a8d4"),

    # 5. World & Racing / Arena (10)
    ("flag_checkered_gp", "Checkered GP", "#0f172a", "#0f172a", "checker", "#f8fafc", "star5", "#ef4444", "#ffd236", "#f8fafc"),
    ("flag_japan_sun", "Rising Sun", "#f8fafc", "#e2e8f0", "rays", "#fca5a5", "ring_sun", "#dc2626", "#991b1b", "#dc2626"),
    ("flag_korea_taegeuk", "Taegeuk Wave", "#f8fafc", "#e2e8f0", "diag", "#cbd5e1", "taegeuk", "#dc2626", "#1d4ed8", "#1d4ed8"),
    ("flag_brazil_diamond", "Samba Diamond", "#15803d", "#166534", "rays", "#4ade80", "diamond", "#facc15", "#1d4ed8", "#facc15"),
    ("flag_uk_union", "Royal Cross", "#1e3a8a", "#172554", "cross", "#dc2626", "star8", "#f8fafc", "#ffd236", "#f8fafc"),
    ("flag_nordic_frost", "Nordic Cross", "#0284c7", "#0369a1", "nordic", "#facc15", "snowflake", "#ffffff", "#e0f2fe", "#facc15"),
    ("flag_usa_stars", "Star Stripes", "#b91c1c", "#991b1b", "stripes", "#f8fafc", "star5", "#1d4ed8", "#ffffff", "#f8fafc"),
    ("flag_pirate_jolly", "Bajak Laut", "#18181b", "#09090b", "diag", "#3f3f46", "skull", "#f8fafc", "#e4e4e7", "#a1a1aa"),
    ("flag_lucky_dice", "Lucky Dice 6", "#065f46", "#064e3b", "grid", "#34d399", "dice6", "#f8fafc", "#ffd236", "#ffd236"),
    ("flag_champion_cup", "Champion Cup", "#1d4ed8", "#1e1b4b", "rays", "#60a5fa", "cup", "#ffd236", "#fef08a", "#ffd236"),
]

assert len(SPECS) == 50, len(SPECS)

for fid, title, bg1, bg2, pat, pat_col, emb, acc, hi, pole in SPECS:
    img = grad_bg(bg1, bg2, vertical=(pat != "split_h"))
    d = ImageDraw.Draw(img, "RGBA")
    add_bg_pattern(d, pat, pat_col)
    draw_emblem(d, emb, acc, hi)
    add_border(d, (*hex_rgb(pole), 235), w=12)
    out = img.resize((256, 160), Image.Resampling.LANCZOS)
    out.save(OUT / f"{fid}.png", optimize=True)

total_kb = sum(f.stat().st_size for f in OUT.glob("*.png")) / 1024.0
print(f"Generated {len(list(OUT.glob('*.png')))} core flag PNGs, total {total_kb:.1f} KB")
