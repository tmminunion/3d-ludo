extends RefCounted
# EsportsStyle.gd — Design System Pro Esports Modern (Dark Obsidian-Navy + Glassmorphism + Aksen Neon/Emas)
# Dipakai seragam untuk 4 halaman utama: Shop (WorkshopPage), Rank (SeasonProgressPage), Leaderboard (RankingPanel), & Profile (ProfilePage).

const BG_DARK: Color = Color(0.03, 0.05, 0.11, 0.94)
const BG_DIM: Color = Color(0.02, 0.04, 0.09, 0.84)
const SURFACE: Color = Color(0.05, 0.09, 0.17, 0.94)
const SURFACE_ALT: Color = Color(0.07, 0.12, 0.22, 0.96)
const SURFACE_DEEP: Color = Color(0.03, 0.06, 0.13, 0.96)
const CARD_BG: Color = Color(0.06, 0.10, 0.20, 0.95)
const CARD_ACTIVE: Color = Color(0.09, 0.16, 0.30, 0.98)
const CARD_LOCKED: Color = Color(0.04, 0.06, 0.12, 0.88)

const BORDER_SUBTLE: Color = Color(0.20, 0.32, 0.54, 0.45)
const BORDER_BRIGHT: Color = Color(0.32, 0.58, 0.95, 0.72)

const CYAN: Color = Color(0.16, 0.88, 1.00)
const GOLD: Color = Color(1.00, 0.80, 0.22)
const EMERALD: Color = Color(0.14, 0.90, 0.56)
const MAGENTA: Color = Color(0.84, 0.30, 1.00)
const CRIMSON: Color = Color(0.98, 0.26, 0.36)
const SILVER: Color = Color(0.78, 0.86, 0.96)
const BRONZE: Color = Color(0.96, 0.56, 0.24)
const TEXT_PRIMARY: Color = Color(0.96, 0.98, 1.00)
const TEXT_MUTED: Color = Color(0.64, 0.76, 0.92)

static func rarity_color(rar: String) -> Color:
	match rar.strip_edges().to_upper():
		"LEGEND", "LEGENDARY", "MYTHIC":
			return GOLD
		"EPIC":
			return MAGENTA
		"RARE":
			return CYAN
		"UNCOMMON":
			return EMERALD
		_:
			return Color(0.45, 0.60, 0.82)

static func with_margins(sb: StyleBoxFlat, l: float, t: float, r: float, b: float) -> StyleBoxFlat:
	sb.content_margin_left = l
	sb.content_margin_top = t
	sb.content_margin_right = r
	sb.content_margin_bottom = b
	return sb

# Panel container utama Esports: gelap tajam, border tipis, garis aksen atas 2px
static func panel_box(accent: Color = CYAN, radius: int = 12, pad: float = 12.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = SURFACE
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.2
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.55)
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 2
	sb.border_width_bottom = 1
	sb.shadow_color = Color(0.0, 0.02, 0.08, 0.55)
	sb.shadow_size = 10
	sb.shadow_offset = Vector2(0, 4)
	return with_margins(sb, pad, pad, pad, pad)

# Header bar glassmorphism gelap dengan garis bawah tipis
static func header_bar_box(accent: Color = CYAN) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.07, 0.14, 0.92)
	sb.set_corner_radius_all(12)
	sb.anti_aliasing = true
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.40)
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 2
	sb.shadow_color = Color(0.0, 0.02, 0.08, 0.45)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 3)
	return with_margins(sb, 12.0, 8.0, 12.0, 8.0)

# Kartu item/tier/profil bergaya Pro Esports dengan aksen warna di atas
static func card_box(accent: Color = CYAN, active: bool = false, locked: bool = false, radius: int = 10, pad: float = 10.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = CARD_ACTIVE if active else (CARD_LOCKED if locked else CARD_BG)
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.2
	var rim: Color = accent if active else (Color(0.35, 0.44, 0.60, 0.40) if locked else Color(accent.r, accent.g, accent.b, 0.42))
	sb.border_color = rim
	sb.border_width_left = 2 if active else 1
	sb.border_width_right = 2 if active else 1
	sb.border_width_top = 3 if active else 2
	sb.border_width_bottom = 2 if active else 1
	sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.22) if active else Color(0.0, 0.01, 0.06, 0.42)
	sb.shadow_size = 10 if active else 5
	sb.shadow_offset = Vector2(0, 3)
	return with_margins(sb, pad, pad, pad, pad)

# Kartu podium Top 3 Leaderboard (#1 Emas, #2 Perak, #3 Perunggu)
static func podium_box(rank_num: int) -> StyleBoxFlat:
	var col: Color = GOLD if rank_num == 1 else (SILVER if rank_num == 2 else BRONZE)
	var bg: Color = Color(0.14, 0.11, 0.04, 0.96) if rank_num == 1 else (Color(0.08, 0.12, 0.20, 0.95) if rank_num == 2 else Color(0.13, 0.08, 0.05, 0.95))
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(12)
	sb.anti_aliasing = true
	sb.border_color = col
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 3
	sb.border_width_bottom = 2
	sb.shadow_color = Color(col.r, col.g, col.b, 0.26)
	sb.shadow_size = 12 if rank_num == 1 else 6
	sb.shadow_offset = Vector2(0, 4)
	return with_margins(sb, 10.0, 8.0, 10.0, 8.0)

# Pil badge kompak (VP, Season, Rarity, Status)
static func pill_box(accent: Color = CYAN, filled: bool = false, radius: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent.r, accent.g, accent.b, 0.20) if not filled else accent
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.72)
	sb.set_border_width_all(1)
	return with_margins(sb, 10.0, 4.0, 10.0, 4.0)

# Tombol Pro Esports tajam & modern (tanpa bevel kartun tebal)
static func style_btn(b: Button, variant: String = "cyan", fs: int = 14, radius: int = 10) -> void:
	var col: Color = CYAN
	var is_solid: bool = true
	var text_col: Color = Color(0.02, 0.06, 0.14)
	match variant:
		"gold":
			col = GOLD
			text_col = Color(0.12, 0.07, 0.01)
		"green", "emerald":
			col = EMERALD
			text_col = Color(0.02, 0.10, 0.06)
		"red", "crimson":
			col = CRIMSON
			text_col = TEXT_PRIMARY
		"magenta":
			col = MAGENTA
			text_col = TEXT_PRIMARY
		"dark", "ghost", "blue":
			col = Color(0.11, 0.18, 0.32)
			is_solid = false
			text_col = TEXT_PRIMARY
		_:
			col = CYAN
			text_col = Color(0.02, 0.06, 0.14)

	var n := StyleBoxFlat.new()
	n.bg_color = col if is_solid else Color(0.07, 0.12, 0.22, 0.95)
	n.set_corner_radius_all(radius)
	n.anti_aliasing = true
	n.border_color = col.lightened(0.25) if is_solid else Color(CYAN.r, CYAN.g, CYAN.b, 0.45)
	n.border_width_left = 1
	n.border_width_right = 1
	n.border_width_top = 2
	n.border_width_bottom = 2
	n.shadow_color = Color(col.r, col.g, col.b, 0.24) if is_solid else Color(0.0, 0.02, 0.08, 0.35)
	n.shadow_size = 6
	n.shadow_offset = Vector2(0, 2)
	with_margins(n, 14.0, 7.0, 14.0, 7.0)

	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = n.bg_color.lightened(0.12)

	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = n.bg_color.darkened(0.12)
	p.shadow_size = 2

	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("disabled", card_box(BORDER_SUBTLE, false, true, radius, 7.0))
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", text_col)
	b.add_theme_color_override("font_hover_color", text_col)
	b.add_theme_color_override("font_pressed_color", text_col)
	b.add_theme_color_override("font_disabled_color", TEXT_MUTED)
	b.add_theme_constant_override("outline_size", 0)

# Tab bar Esports dengan garis bawah neon menyala saat aktif
static func style_tab(b: Button, active: bool, accent: Color = CYAN, fs: int = 14) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent.r, accent.g, accent.b, 0.16) if active else Color(0.05, 0.09, 0.17, 0.90)
	sb.set_corner_radius_all(8)
	sb.anti_aliasing = true
	sb.border_color = accent if active else BORDER_SUBTLE
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 3 if active else 1
	if active:
		sb.shadow_color = Color(accent.r, accent.g, accent.b, 0.22)
		sb.shadow_size = 6
	with_margins(sb, 10.0, 8.0, 10.0, 8.0)

	var h := sb.duplicate() as StyleBoxFlat
	h.bg_color = sb.bg_color.lightened(0.08)

	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", TEXT_PRIMARY if active else TEXT_MUTED)
	b.add_theme_color_override("font_hover_color", TEXT_PRIMARY)
	b.add_theme_color_override("font_pressed_color", TEXT_PRIMARY)
	b.add_theme_constant_override("outline_size", 0)

# Progress bar slim Pro Esports
static func style_progress_bar(pb: ProgressBar, accent: Color = CYAN, radius: int = 6) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = SURFACE_DEEP
	bg.set_corner_radius_all(radius)
	bg.border_color = BORDER_SUBTLE
	bg.set_border_width_all(1)
	pb.add_theme_stylebox_override("background", bg)

	var fl := StyleBoxFlat.new()
	fl.bg_color = accent
	fl.set_corner_radius_all(radius)
	fl.border_color = accent.lightened(0.35)
	fl.border_width_top = 1
	pb.add_theme_stylebox_override("fill", fl)

# Ubah ToonKit.ToonPanel (VBoxContainer dengan ribbon + outer + inner biru cerah) menjadi panel Dark Obsidian Pro Esports
static func apply_to_toon_panel(tp: Control, accent: Color = CYAN) -> void:
	if tp == null or tp.get_child_count() < 2:
		return
	var rib := tp.get_child(0) as PanelContainer
	if rib != null:
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = SURFACE_DEEP
		rsb.set_corner_radius_all(10)
		rsb.anti_aliasing = true
		rsb.border_color = accent
		rsb.border_width_left = 1
		rsb.border_width_right = 1
		rsb.border_width_top = 2
		rsb.border_width_bottom = 2
		rsb.shadow_color = Color(accent.r, accent.g, accent.b, 0.25)
		rsb.shadow_size = 8
		rib.add_theme_stylebox_override("panel", with_margins(rsb, 18.0, 4.0, 18.0, 5.0))
	var outer := tp.get_child(1) as PanelContainer
	if outer != null:
		outer.add_theme_stylebox_override("panel", panel_box(accent, 14, 0.0))
		if outer.get_child_count() >= 1:
			var inner := outer.get_child(0) as PanelContainer
			if inner != null:
				var isb := StyleBoxFlat.new()
				isb.bg_color = Color(0.03, 0.06, 0.13, 0.72)
				isb.set_corner_radius_all(12)
				isb.anti_aliasing = true
				isb.border_color = BORDER_SUBTLE
				isb.set_border_width_all(1)
				inner.add_theme_stylebox_override("panel", with_margins(isb, 12.0, 22.0, 12.0, 12.0))
