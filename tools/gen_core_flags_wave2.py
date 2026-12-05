import math
from pathlib import Path
from PIL import Image, ImageDraw
import importlib.util

spec = importlib.util.spec_from_file_location("gcf", "3d-ludo/tools/gen_core_flags.py")
base = importlib.util.module_from_spec(spec)
spec.loader.exec_module(base)

OUT = base.OUT
W, H = base.W, base.H

def draw_emblem_w2(d, emb, acc, hi):
    cx, cy = W // 2, H // 2
    ac = (*base.hex_rgb(acc), 255)
    hc = (*base.hex_rgb(hi), 255)
    dk = (12, 18, 34, 235)
    if emb == "shuriken":
        for i in range(4):
            a = i * math.pi / 2
            pts = [
                (cx, cy),
                (cx + math.cos(a - 0.35) * 44, cy + math.sin(a - 0.35) * 44),
                (cx + math.cos(a) * 102, cy + math.sin(a) * 102),
                (cx + math.cos(a + 0.25) * 52, cy + math.sin(a + 0.25) * 52),
            ]
            d.polygon(pts, fill=ac, outline=hc)
        d.ellipse([cx - 22, cy - 22, cx + 22, cy + 22], fill=dk, outline=hc, width=6)
    elif emb == "gear":
        for i in range(10):
            a = i * math.tau / 10
            p1 = (cx + math.cos(a - 0.14) * 96, cy + math.sin(a - 0.14) * 96)
            p2 = (cx + math.cos(a + 0.14) * 96, cy + math.sin(a + 0.14) * 96)
            p3 = (cx + math.cos(a + 0.20) * 68, cy + math.sin(a + 0.20) * 68)
            p4 = (cx + math.cos(a - 0.20) * 68, cy + math.sin(a - 0.20) * 68)
            d.polygon([p1, p2, p3, p4], fill=ac)
        d.ellipse([cx - 72, cy - 72, cx + 72, cy + 72], fill=ac, outline=hc, width=6)
        d.ellipse([cx - 34, cy - 34, cx + 34, cy + 34], fill=dk, outline=hc, width=6)
    elif emb == "eye":
        d.polygon([(cx - 112, cy), (cx - 48, cy - 58), (cx + 48, cy - 58), (cx + 112, cy), (cx + 48, cy + 58), (cx - 48, cy + 58)], fill=dk, outline=ac, width=8)
        d.ellipse([cx - 44, cy - 44, cx + 44, cy + 44], fill=ac, outline=hc, width=5)
        d.ellipse([cx - 18, cy - 18, cx + 18, cy + 18], fill=dk)
        d.ellipse([cx - 26, cy - 26, cx - 12, cy - 12], fill=hc)
    elif emb == "atom":
        for ang_deg in (0, 60, 120):
            pts = []
            rad = math.radians(ang_deg)
            for k in range(49):
                t = k * math.tau / 48
                ex, ey = math.cos(t) * 96, math.sin(t) * 38
                rx = ex * math.cos(rad) - ey * math.sin(rad)
                ry = ex * math.sin(rad) + ey * math.cos(rad)
                pts.append((cx + rx, cy + ry))
            d.line(pts, fill=ac, width=7)
        d.ellipse([cx - 22, cy - 22, cx + 22, cy + 22], fill=hc, outline=ac, width=4)
    elif emb == "anchor":
        d.ellipse([cx - 22, cy - 92, cx + 22, cy - 48], outline=hc, width=9)
        d.line([(cx, cy - 48), (cx, cy + 78)], fill=ac, width=14)
        d.line([(cx - 48, cy - 24), (cx + 48, cy - 24)], fill=hc, width=12)
        d.arc([cx - 76, cy - 14, cx + 76, cy + 88], 10, 170, fill=ac, width=14)
        for s in (-1, 1):
            d.polygon([(cx + s * 72, cy + 28), (cx + s * 96, cy + 50), (cx + s * 58, cy + 54)], fill=hc)
    elif emb == "compass":
        d.ellipse([cx - 88, cy - 88, cx + 88, cy + 88], fill=dk, outline=ac, width=7)
        base.draw_star(d, cx, cy, 86, 22, 4, hc, ac, 4)
        base.draw_star(d, cx, cy, 56, 16, 4, ac)
        d.ellipse([cx - 16, cy - 16, cx + 16, cy + 16], fill=dk, outline=hc, width=4)
    elif emb == "trident":
        d.line([(cx, cy - 94), (cx, cy + 92)], fill=ac, width=12)
        d.line([(cx - 56, cy - 14), (cx + 56, cy - 14)], fill=ac, width=10)
        for s in (-1, 1):
            d.line([(cx + s * 56, cy - 14), (cx + s * 56, cy - 72)], fill=ac, width=10)
            d.polygon([(cx + s * 56, cy - 94), (cx + s * 42, cy - 64), (cx + s * 70, cy - 64)], fill=hc)
        d.polygon([(cx, cy - 104), (cx - 18, cy - 66), (cx + 18, cy - 66)], fill=hc)
    elif emb == "hourglass":
        d.rectangle([cx - 66, cy - 90, cx + 66, cy - 74], fill=hc)
        d.rectangle([cx - 66, cy + 74, cx + 66, cy + 90], fill=hc)
        d.polygon([(cx - 54, cy - 74), (cx + 54, cy - 74), (cx, cy), (cx - 54, cy + 74), (cx + 54, cy + 74)], fill=ac, outline=hc)
        d.polygon([(cx - 34, cy + 68), (cx + 34, cy + 68), (cx, cy + 20)], fill=hc)
    elif emb == "yinyang":
        d.ellipse([cx - 82, cy - 82, cx + 82, cy + 82], fill=ac, outline=hc, width=6)
        d.pieslice([cx - 82, cy - 82, cx + 82, cy + 82], 270, 90, fill=dk)
        d.ellipse([cx - 41, cy - 82, cx + 41, cy], fill=ac)
        d.ellipse([cx - 41, cy, cx + 41, cy + 82], fill=dk)
        d.ellipse([cx - 14, cy - 55, cx + 14, cy - 27], fill=dk)
        d.ellipse([cx - 14, cy + 27, cx + 14, cy + 55], fill=ac)
    elif emb == "heart":
        pts = []
        for i in range(48):
            t = i * math.tau / 48
            x = 16 * (math.sin(t) ** 3)
            y = -(13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))
            pts.append((cx + x * 5.2, cy + y * 5.2 + 6))
        d.polygon(pts, fill=ac)
        d.line(pts + [pts[0]], fill=hc, width=7)
    elif emb == "beast":
        # Fierce geometric esport beast mask (wolf/tiger/fox)
        d.polygon([
            (cx, cy + 94), (cx - 66, cy + 30), (cx - 82, cy - 36), (cx - 68, cy - 96),
            (cx - 24, cy - 54), (cx, cy - 64), (cx + 24, cy - 54),
            (cx + 68, cy - 96), (cx + 82, cy - 36), (cx + 66, cy + 30),
        ], fill=ac, outline=hc)
        # Fierce eyes
        d.polygon([(cx - 50, cy - 18), (cx - 14, cy - 2), (cx - 42, cy + 8)], fill=dk)
        d.polygon([(cx + 50, cy - 18), (cx + 14, cy - 2), (cx + 42, cy + 8)], fill=dk)
        d.polygon([(cx - 40, cy - 12), (cx - 20, cy - 3), (cx - 36, cy + 2)], fill=hc)
        d.polygon([(cx + 40, cy - 12), (cx + 20, cy - 3), (cx + 36, cy + 2)], fill=hc)
        # Snout
        d.polygon([(cx - 20, cy + 34), (cx + 20, cy + 34), (cx, cy + 58)], fill=dk)
    elif emb == "ship":
        # Stylized Pinisi sailboat crest
        d.polygon([(cx - 86, cy + 44), (cx + 86, cy + 44), (cx + 56, cy + 82), (cx - 56, cy + 82)], fill=ac, outline=hc)
        d.polygon([(cx - 8, cy + 40), (cx - 8, cy - 86), (cx - 76, cy + 30)], fill=hc)
        d.polygon([(cx + 8, cy + 40), (cx + 8, cy - 72), (cx + 78, cy + 30)], fill=ac, outline=hc)
        d.line([(cx - 98, cy + 92), (cx + 98, cy + 92)], fill=hc, width=7)
    elif emb == "roof":
        # Minang Rumah Gadang horned roof crest
        d.polygon([(cx - 116, cy - 54), (cx - 56, cy + 16), (cx, cy - 68), (cx + 56, cy + 16), (cx + 116, cy - 54), (cx + 88, cy + 54), (cx - 88, cy + 54)], fill=ac, outline=hc)
        d.rectangle([cx - 64, cy + 54, cx + 64, cy + 82], fill=hc)
    elif emb == "prism":
        d.polygon([(cx, cy - 96), (cx + 76, cy + 10), (cx, cy + 96), (cx - 76, cy + 10)], fill=ac, outline=hc)
        d.line([(cx, cy - 96), (cx, cy + 96)], fill=hc, width=6)
        d.line([(cx - 76, cy + 10), (cx + 76, cy + 10)], fill=hc, width=6)
    elif emb == "radar":
        for r in (88, 60, 32):
            d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=ac, width=5)
        d.line([(cx - 94, cy), (cx + 94, cy)], fill=ac, width=4)
        d.line([(cx, cy - 94), (cx, cy + 94)], fill=ac, width=4)
        d.pieslice([cx - 88, cy - 88, cx + 88, cy + 88], 290, 355, fill=(*base.hex_rgb(hi), 150))
        d.ellipse([cx - 12, cy - 12, cx + 12, cy + 12], fill=hc)
    else:
        base.draw_emblem(d, emb, acc, hi)

SPECS_W2 = [
    # 1. Esport Beasts & Clans (10)
    ("flag_wolf_pack", "Wolf Pack", "#0f172a", "#1e3a8a", "chevron", "#38bdf8", "beast", "#e2e8f0", "#38e8ff", "#38bdf8"),
    ("flag_tiger_claw", "Tiger Claw", "#451a03", "#9a3412", "diag", "#f97316", "beast", "#fb923c", "#fef08a", "#fb923c"),
    ("flag_viper_fang", "Viper Fang", "#052e16", "#14532d", "grid", "#22c55e", "beast", "#4ade80", "#ecfccb", "#4ade80"),
    ("flag_hawk_strike", "Hawk Strike", "#1e1b4b", "#312e81", "rays", "#818cf8", "garuda", "#c7d2fe", "#38bdf8", "#818cf8"),
    ("flag_bear_iron", "Iron Bear", "#1f2937", "#111827", "stripes", "#9ca3af", "beast", "#d1d5db", "#f59e0b", "#d1d5db"),
    ("flag_shark_fin", "Shark Fin", "#082f49", "#0c4a6e", "chevron", "#0ea5e9", "wave", "#38bdf8", "#ffffff", "#38bdf8"),
    ("flag_lion_gold", "Golden Lion", "#7f1d1d", "#450a0a", "rays", "#fbbf24", "beast", "#ffd236", "#fff7cc", "#ffd236"),
    ("flag_owl_night", "Night Owl", "#1e1042", "#090418", "grid", "#a855f7", "eye", "#c084fc", "#38bdf8", "#c084fc"),
    ("flag_bull_fury", "Bull Fury", "#4c0519", "#881337", "diag", "#fb7185", "beast", "#f43f5e", "#fde047", "#f43f5e"),
    ("flag_fox_spirit", "Fox Spirit", "#7c2d12", "#431407", "rays", "#fb923c", "beast", "#ff6b35", "#ffffff", "#fb923c"),

    # 2. Nusantara & Budaya Daerah (10)
    ("flag_barong_bali", "Barong Bali", "#7f1d1d", "#1c0404", "rays", "#fbbf24", "beast", "#ffbe18", "#fef08a", "#fbbf24"),
    ("flag_songket_palembang", "Songket Emas", "#6b0f1a", "#38050b", "diag", "#f59e0b", "diamond", "#ffd236", "#fff4c2", "#ffd236"),
    ("flag_pinisi_makassar", "Pinisi Bahari", "#0c4a6e", "#082f49", "stripes", "#38bdf8", "ship", "#f59e0b", "#ffffff", "#38bdf8"),
    ("flag_rumah_gadang", "Minang Crest", "#78350f", "#451a03", "chevron", "#f59e0b", "roof", "#ef4444", "#fde047", "#f59e0b"),
    ("flag_kujang_sunda", "Kujang Sunda", "#064e3b", "#022c22", "diag", "#34d399", "sword", "#ffd236", "#ecfdf5", "#34d399"),
    ("flag_rencong_aceh", "Rencong Aceh", "#14532d", "#052e16", "rays", "#22c55e", "crescent", "#f8fafc", "#ffd236", "#ffd236"),
    ("flag_mandau_dayak", "Mandau Dayak", "#450a0a", "#18181b", "chevron", "#ef4444", "shield", "#fbbf24", "#ffffff", "#ef4444"),
    ("flag_cendrawasih", "Cendrawasih", "#065f46", "#0f172a", "rays", "#fbbf24", "garuda", "#fbbf24", "#34d399", "#fbbf24"),
    ("flag_kawung_royal", "Batik Kawung", "#3b1d0a", "#1c0d04", "grid", "#d97706", "lotus", "#fbbf24", "#fef3c7", "#d97706"),
    ("flag_nusantara_navy", "Bahari Nusantara", "#0a1f44", "#041024", "stripes", "#38bdf8", "anchor", "#ffd236", "#ffffff", "#ffd236"),

    # 3. Sci-Fi, Mecha & Gaming (10)
    ("flag_mecha_unit", "Mecha Unit", "#1e293b", "#0f172a", "chevron", "#ef4444", "hex", "#ef4444", "#38bdf8", "#ef4444"),
    ("flag_cyber_eye", "Cyber Eye", "#041c2c", "#082f49", "grid", "#00f0ff", "eye", "#00f0ff", "#ffffff", "#00f0ff"),
    ("flag_atom_fusion", "Atom Fusion", "#170b3b", "#090418", "rays", "#818cf8", "atom", "#38bdf8", "#f472b6", "#38bdf8"),
    ("flag_shuriken_neon", "Neon Shuriken", "#18181b", "#09090b", "diag", "#f43f5e", "shuriken", "#f43f5e", "#22d3ee", "#f43f5e"),
    ("flag_chess_king", "Grandmaster", "#0f172a", "#1e293b", "checker", "#334155", "crown", "#ffd236", "#ffffff", "#ffd236"),
    ("flag_prism_crystal", "Prism Crystal", "#1e1b4b", "#0f172a", "rays", "#e879f9", "prism", "#38bdf8", "#f0abfc", "#e879f9"),
    ("flag_stealth_wing", "Stealth Wing", "#111827", "#030712", "chevron", "#38bdf8", "garuda", "#475569", "#38e8ff", "#38e8ff"),
    ("flag_radar_pulse", "Radar Pulse", "#022c22", "#052e16", "grid", "#10b981", "radar", "#34d399", "#a7f3d0", "#34d399"),
    ("flag_pixel_heart", "Arcade Heart", "#3b0764", "#1e1b4b", "grid", "#ec4899", "heart", "#ff2e93", "#fde047", "#ff2e93"),
    ("flag_retro_wave", "Retro Wave", "#4a044e", "#1e1b4b", "stripes", "#22d3ee", "prism", "#f472b6", "#22d3ee", "#f472b6"),

    # 4. Adventure, Sea & Steampunk (10)
    ("flag_anchor_royal", "Royal Anchor", "#172554", "#0f172a", "stripes", "#60a5fa", "anchor", "#fbbf24", "#ffffff", "#fbbf24"),
    ("flag_compass_gold", "Golden Compass", "#3f220c", "#1c0e04", "rays", "#d97706", "compass", "#fbbf24", "#fef3c7", "#fbbf24"),
    ("flag_steampunk_gear", "Copper Gear", "#431407", "#1c0802", "grid", "#ea580c", "gear", "#f59e0b", "#fde68a", "#f59e0b"),
    ("flag_trident_sea", "Poseidon Trident", "#083344", "#0c4a6e", "rays", "#22d3ee", "trident", "#ffd236", "#e0f2fe", "#22d3ee"),
    ("flag_hourglass_time", "Chrono Sand", "#1e1b4b", "#0f172a", "diag", "#a78bfa", "hourglass", "#fbbf24", "#e0e7ff", "#fbbf24"),
    ("flag_meteor_strike", "Meteor Strike", "#2e1065", "#450a0a", "diag", "#f97316", "flame", "#f97316", "#fde047", "#f97316"),
    ("flag_yin_yang", "Harmony Zen", "#1e293b", "#0f172a", "rays", "#94a3b8", "yinyang", "#f8fafc", "#38bdf8", "#f8fafc"),
    ("flag_emerald_dragon", "Jade Crest", "#064e3b", "#022c22", "chevron", "#10b981", "prism", "#34d399", "#fef08a", "#34d399"),
    ("flag_ruby_rose", "Crimson Rose", "#4c0519", "#1f040b", "rays", "#e11d48", "lotus", "#fb7185", "#ffe4e6", "#fb7185"),
    ("flag_diamond_ace", "Diamond Ace", "#0f172a", "#020617", "diag", "#38bdf8", "diamond", "#38bdf8", "#ffffff", "#38bdf8"),
]

assert len(SPECS_W2) == 40, len(SPECS_W2)

for fid, title, bg1, bg2, pat, pat_col, emb, acc, hi, pole in SPECS_W2:
    img = base.grad_bg(bg1, bg2, vertical=(pat != "split_h"))
    d = ImageDraw.Draw(img, "RGBA")
    base.add_bg_pattern(d, pat, pat_col)
    draw_emblem_w2(d, emb, acc, hi)
    base.add_border(d, (*base.hex_rgb(pole), 235), w=12)
    out = img.resize((256, 160), Image.Resampling.LANCZOS)
    out.save(OUT / f"{fid}.png", optimize=True)

total_cnt = len(list(OUT.glob("*.png")))
total_kb = sum(f.stat().st_size for f in OUT.glob("*.png")) / 1024.0
print(f"Wave 2 OK! Total core flag PNGs: {total_cnt}, total size: {total_kb:.1f} KB")
