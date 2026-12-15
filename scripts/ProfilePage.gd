extends VBoxContainer
# ProfilePage.gd — Halaman Profil & Avatar Pemain bergaya AAA Hexagon HUD Cyber-Esports:
# - Header: tombol KEMBALI cyan ber-chevron, banner trapezoid PROFIL & AVATAR PEMAIN bermahkota dua warna, & pil status Rank/Dompet
# - Kolom Kiri: Bingkai HUD cyan-ke-magenta berisi preview avatar cincin neon, identitas + lencana status,
#   ubah nama (LineEdit + ACAK + SIMPAN), 4 kartu statistik HUD, 4 pelat warna tim bersayap, & CTA emas SELESAI & KEMBALI
# - Kolom Kanan: Bingkai HUD dengan 5 tab kategori heksagonal, info koleksi + 6 chip Bingkai Neon, & grid 5x2 kartu avatar berbintang

const UiTheme = preload("res://scripts/UiTheme.gd")
const LobbyKit = preload("res://scripts/LobbyKit.gd")
const ToonKit = preload("res://scripts/ToonKit.gd")
const ToonStyle = preload("res://scripts/ToonStyle.gd")
const EsportsStyle = preload("res://scripts/EsportsStyle.gd")
const TeamColors = preload("res://scripts/TeamColors.gd")
const PlayerProfile = preload("res://scripts/PlayerProfile.gd")
const PlayerWallet = preload("res://scripts/PlayerWallet.gd")
const AvatarCatalog = preload("res://scripts/AvatarCatalog.gd")
const PawnCatalog = preload("res://scripts/PawnCatalog.gd")
const LudoCatalog = preload("res://modes/ludo/LudoCatalog.gd")
const LudoBoardBuilder = preload("res://modes/ludo/LudoBoardBuilder.gd")

const NEON: Color = Color(0.16, 0.88, 1.0)
const AQUA: Color = Color(0.14, 0.98, 0.92)
const GOLD: Color = Color(1.0, 0.80, 0.16)
const COPPER: Color = Color(0.96, 0.56, 0.14)
const EMERALD: Color = Color(0.14, 0.94, 0.56)
const VIOLET: Color = Color(0.66, 0.28, 1.0)
const MAGENTA: Color = Color(0.88, 0.24, 1.0)

signal back_requested
signal profile_updated
signal settings_requested
signal color_selected(color_idx: int)

var _color_idx: int = 0
var _sel_avatar: String = "av_01"
var _sel_frame: String = "cyan"
var _active_tab: int = 0

var _header_pill: HeaderStatusPill = null
var _hdr_vp_lbl: Label = null
var _hdr_pts_lbl: Label = null
var _hero: HeroShowcase = null
var _xp_tile: StatHudTile = null
var _stat_main: StatHudTile = null
var _stat_lose: StatHudTile = null
var _uid_lbl: Label = null
var _uid_copy: String = ""
var _avatar_preview: AvatarPreviewRing = null
var _left_scroll: ScrollContainer = null
var _avatar_title_lbl: Label = null
var _title_btn: Button = null
var _avatar_rarity_pill: StatusBadgePill = null
var _unlock_pill: StatusBadgePill = null
var _name_display: Label = null
var _name_input: LineEdit = null
var _save_status: Label = null
var _coins_tile: StatHudTile = null
var _gems_tile: StatHudTile = null
var _wave_tile: StatHudTile = null
var _trophy_tile: StatHudTile = null
var _gallery_hdr_lbl: Label = null
var _tab_meta_lbl: Label = null
var _swatches: Dictionary = {}
var _frame_btns: Dictionary = {}
var _tab_btns: Dictionary = {}
var _avatar_grid: GridContainer = null
var _avatar_tiles: Dictionary = {}
var _google_lbl: Label = null
var _google_btn: GoogleSignInBtn = null
var _google_pill: StatusBadgePill = null
var _online_pill: StatusBadgePill = null
var _filter_opt: OptionButton = null
var _filter_mode: int = 0   # 0 semua, 1 terbuka, 2 terkunci
var _sel_pawn: String = PawnCatalog.DEFAULT_PAWN_ID
var _right_section: String = "avatar" # "avatar" | "pawn"
var _sec_btns: Dictionary = {}
var _avatar_section_box: VBoxContainer = null
var _pawn_section_box: VBoxContainer = null
var _dice_section_box: VBoxContainer = null
var _flag_section_box: VBoxContainer = null
var _dice_grid: GridContainer = null
var _flag_grid: GridContainer = null
var _dice_cards: Dictionary = {}
var _flag_cards: Dictionary = {}
var _sel_dice: String = LudoCatalog.DEFAULT_DICE_ID
var _sel_flag: String = LudoCatalog.DEFAULT_FLAG_ID
var _dice_status_lbl: Label = null
var _flag_status_lbl: Label = null
var _pawn_grid: GridContainer = null
var _pawn_tiles: Dictionary = {}
var _pawn_grid_dirty: bool = true
var _pawn_preview_cam: Camera3D = null
var _pawn_preview_pivot: Node3D = null
var _pawn_pedestal_mat: StandardMaterial3D = null
var _pawn_preview_key: String = ""
var _pawn_name_lbl: Label = null
var _pawn_desc_lbl: Label = null
var _pawn_rar_pill: StatusBadgePill = null
var _pawn_state_lbl: Label = null
var _pawn_hdr_lbl: Label = null
var _pawn_badge_pill: StatusBadgePill = null


# =========================================================================
# TOMBOL IKONIK GOOGLE SIGN-IN BESAR (Logo G 4-Warna Resmi Vektor)
# =========================================================================
class GoogleSignInBtn extends Button:
	var _linked: bool = false
	var _busy: bool = false

	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		alignment = HORIZONTAL_ALIGNMENT_CENTER
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		set_linked_mode(false, false)

	func _make_sb(bg: Color, border: Color, bw: int, pad_l: int, pad_v: int) -> StyleBoxFlat:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg
		sb.border_color = border
		sb.set_border_width_all(bw)
		sb.set_corner_radius_all(14)
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
		sb.shadow_size = 8
		sb.shadow_offset = Vector2(0, 3)
		sb.content_margin_left = pad_l
		sb.content_margin_right = 18
		sb.content_margin_top = pad_v
		sb.content_margin_bottom = pad_v
		return sb

	func set_linked_mode(linked: bool, busy: bool = false) -> void:
		_linked = linked
		_busy = busy
		disabled = busy
		if linked:
			custom_minimum_size = Vector2(158, 42)
			text = "KELUAR"
			add_theme_font_size_override("font_size", 14)
			add_theme_color_override("font_color", Color(1.0, 0.72, 0.76))
			add_theme_color_override("font_hover_color", Color(1.0, 0.88, 0.90))
			add_theme_color_override("font_pressed_color", Color(1.0, 0.94, 0.95))
			add_theme_color_override("font_disabled_color", Color(0.65, 0.52, 0.55))
			add_theme_constant_override("outline_size", 2)
			add_theme_color_override("font_outline_color", Color(0.06, 0.02, 0.04))
			add_theme_stylebox_override("normal", _make_sb(Color(0.18, 0.05, 0.09, 0.92), Color(0.96, 0.34, 0.44, 0.85), 2, 44, 8))
			add_theme_stylebox_override("hover", _make_sb(Color(0.28, 0.08, 0.14, 0.96), Color(1.0, 0.50, 0.58, 0.95), 2, 44, 8))
			add_theme_stylebox_override("pressed", _make_sb(Color(0.36, 0.10, 0.18, 0.98), Color(1.0, 0.72, 0.76, 1.0), 2, 44, 8))
			add_theme_stylebox_override("disabled", _make_sb(Color(0.12, 0.05, 0.08, 0.70), Color(0.50, 0.25, 0.30, 0.50), 2, 44, 8))
		else:
			custom_minimum_size = Vector2(196, 44)
			text = "Menghubungkan..." if busy else "Masuk Google"
			add_theme_font_size_override("font_size", 15)
			add_theme_color_override("font_color", Color(0.12, 0.15, 0.20))
			add_theme_color_override("font_hover_color", Color(0.08, 0.11, 0.16))
			add_theme_color_override("font_pressed_color", Color(0.05, 0.08, 0.12))
			add_theme_color_override("font_disabled_color", Color(0.38, 0.44, 0.52))
			add_theme_constant_override("outline_size", 0)
			add_theme_stylebox_override("normal", _make_sb(Color(0.99, 0.99, 1.0), Color(0.26, 0.52, 0.96, 0.88), 2, 46, 8))
			add_theme_stylebox_override("hover", _make_sb(Color(0.93, 0.96, 1.0), Color(0.16, 0.88, 1.0, 0.98), 3, 46, 8))
			add_theme_stylebox_override("pressed", _make_sb(Color(0.86, 0.91, 0.98), Color(1.0, 0.80, 0.16, 1.0), 3, 46, 8))
			add_theme_stylebox_override("disabled", _make_sb(Color(0.84, 0.87, 0.92, 0.92), Color(0.48, 0.56, 0.68, 0.65), 2, 46, 8))
		queue_redraw()

	func _draw() -> void:
		var h: float = size.y
		if h <= 4.0:
			return
		var cy: float = h * 0.5
		var cx: float = 23.0 if _linked else 25.0
		var r: float = 8.5 if _linked else 9.5
		var w: float = 3.2 if _linked else 3.6

		# Lingkaran dasar putih lembut saat mode linked agar logo G tetap kontras di tombol gelap
		if _linked:
			draw_circle(Vector2(cx, cy), r + 4.0, Color(0.98, 0.99, 1.0, 0.96))
		else:
			draw_circle(Vector2(cx, cy), r + 5.0, Color(0.94, 0.96, 0.99, 1.0))

		# Logo ikonik Google "G" 4 warna resmi: Merah, Kuning, Hijau, Biru
		var col_red := Color(0.918, 0.263, 0.208)    # #EA4335
		var col_yellow := Color(0.984, 0.737, 0.020) # #FBBC05
		var col_green := Color(0.204, 0.659, 0.325)  # #34A853
		var col_blue := Color(0.259, 0.522, 0.957)   # #4285F4

		draw_arc(Vector2(cx, cy), r, deg_to_rad(-146.0), deg_to_rad(-36.0), 20, col_red, w, true)
		draw_arc(Vector2(cx, cy), r, deg_to_rad(142.0), deg_to_rad(216.0), 16, col_yellow, w, true)
		draw_arc(Vector2(cx, cy), r, deg_to_rad(36.0), deg_to_rad(146.0), 20, col_green, w, true)
		draw_arc(Vector2(cx, cy), r, deg_to_rad(-8.0), deg_to_rad(42.0), 16, col_blue, w, true)
		# Palang horizontal biru khas huruf G Google
		draw_rect(Rect2(cx - 0.5, cy - w * 0.46, r + w * 0.48, w * 0.92), col_blue, true)


# =========================================================================
# HELPER VEKTOR LOKAL (Aman diakses dari semua inner class tanpa class_name)
# =========================================================================
class Gfx:
	static func chamfer_poly(w: float, h: float, cut: float, inset: float = 2.0, top_pad: float = 0.0) -> PackedVector2Array:
		var c: float = minf(cut, minf(w, h) * 0.36)
		var l: float = inset
		var r: float = w - inset
		var t: float = inset + top_pad
		var b: float = h - inset
		return PackedVector2Array([
			Vector2(l + c, t),
			Vector2(r - c, t),
			Vector2(r, t + c),
			Vector2(r, b - c),
			Vector2(r - c, b),
			Vector2(l + c, b),
			Vector2(l, b - c),
			Vector2(l, t + c),
		])

	static func hex_poly(center: Vector2, r: float, rot_deg: float = -30.0) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in range(6):
			var a: float = deg_to_rad(60.0 * float(i) + rot_deg)
			pts.append(center + Vector2(cos(a), sin(a)) * r)
		return pts

	static func draw_star5(canvas: CanvasItem, center: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array()
		var r_in: float = r * 0.44
		for i in range(10):
			var ang: float = -PI * 0.5 + float(i) * (PI / 5.0)
			var rad: float = r if (i % 2 == 0) else r_in
			pts.append(center + Vector2(cos(ang), sin(ang)) * rad)
		canvas.draw_colored_polygon(pts, col)

	static func draw_crown(canvas: CanvasItem, center: Vector2, r: float, fill_col: Color, hi_col: Color) -> void:
		var hw: float = r * 1.12
		var top_y: float = center.y - r * 0.76
		var mid_y: float = center.y + r * 0.04
		var bot_y: float = center.y + r * 0.64
		var body := PackedVector2Array([
			Vector2(center.x - hw * 0.78, bot_y),
			Vector2(center.x - hw, top_y + r * 0.28),
			Vector2(center.x - hw * 0.40, mid_y),
			Vector2(center.x, top_y),
			Vector2(center.x + hw * 0.40, mid_y),
			Vector2(center.x + hw, top_y + r * 0.28),
			Vector2(center.x + hw * 0.78, bot_y),
		])
		canvas.draw_colored_polygon(body, fill_col)
		var facet := PackedVector2Array([
			Vector2(center.x, top_y),
			Vector2(center.x + hw * 0.40, mid_y),
			Vector2(center.x, bot_y),
			Vector2(center.x - hw * 0.40, mid_y),
		])
		canvas.draw_colored_polygon(facet, Color(hi_col.r, hi_col.g, hi_col.b, 0.48))
		canvas.draw_line(
			Vector2(center.x - hw * 0.76, bot_y + r * 0.16),
			Vector2(center.x + hw * 0.76, bot_y + r * 0.16),
			hi_col,
			maxf(1.4, r * 0.16),
			true
		)

	static func draw_trophy(canvas: CanvasItem, center: Vector2, r: float, col: Color) -> void:
		var cup := PackedVector2Array([
			Vector2(center.x - r * 0.60, center.y - r * 0.62),
			Vector2(center.x + r * 0.60, center.y - r * 0.62),
			Vector2(center.x + r * 0.38, center.y + r * 0.12),
			Vector2(center.x - r * 0.38, center.y + r * 0.12),
		])
		canvas.draw_colored_polygon(cup, col)
		canvas.draw_arc(Vector2(center.x - r * 0.56, center.y - r * 0.30), r * 0.24, PI * 0.5, PI * 1.5, 10, col, 1.8, true)
		canvas.draw_arc(Vector2(center.x + r * 0.56, center.y - r * 0.30), r * 0.24, -PI * 0.5, PI * 0.5, 10, col, 1.8, true)
		canvas.draw_line(Vector2(center.x, center.y + r * 0.10), Vector2(center.x, center.y + r * 0.50), col, 2.2, true)
		canvas.draw_line(Vector2(center.x - r * 0.42, center.y + r * 0.56), Vector2(center.x + r * 0.42, center.y + r * 0.56), col.lightened(0.28), 2.4, true)

	static func draw_gem(canvas: CanvasItem, center: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array([
			center + Vector2(-r * 0.52, -r * 0.78),
			center + Vector2(r * 0.52, -r * 0.78),
			center + Vector2(r * 0.92, -r * 0.18),
			center + Vector2(0.0, r * 0.92),
			center + Vector2(-r * 0.92, -r * 0.18),
		])
		canvas.draw_colored_polygon(pts, col)
		var hi := PackedVector2Array([
			center + Vector2(-r * 0.52, -r * 0.78),
			center + Vector2(r * 0.52, -r * 0.78),
			center + Vector2(0.0, -r * 0.18),
		])
		canvas.draw_colored_polygon(hi, Color(1.0, 1.0, 1.0, 0.42))
		var loop := pts.duplicate()
		loop.append(pts[0])
		canvas.draw_polyline(loop, col.lightened(0.32), 1.5, true)

	static func draw_check(canvas: CanvasItem, center: Vector2, r: float, col: Color, width: float = 2.4) -> void:
		var p1: Vector2 = center + Vector2(-r * 0.66, r * 0.04)
		var p2: Vector2 = center + Vector2(-r * 0.14, r * 0.56)
		var p3: Vector2 = center + Vector2(r * 0.72, -r * 0.52)
		canvas.draw_line(p1, p2, col, width, true)
		canvas.draw_line(p2, p3, col, width, true)

	static func draw_lock(canvas: CanvasItem, center: Vector2, r: float, col: Color) -> void:
		var bw: float = r * 1.14
		var bh: float = r * 0.88
		var body_rect := Rect2(Vector2(center.x - bw * 0.5, center.y - r * 0.06), Vector2(bw, bh))
		canvas.draw_arc(Vector2(center.x, center.y - r * 0.12), r * 0.38, PI, TAU, 14, col, 2.0, true)
		canvas.draw_rect(body_rect, Color(col.r, col.g, col.b, 0.28), true)
		canvas.draw_rect(body_rect, col, false, 1.8)
		canvas.draw_circle(Vector2(center.x, center.y + r * 0.36), maxf(1.4, r * 0.15), col)

	static func draw_dice(canvas: CanvasItem, center: Vector2, r: float, col: Color) -> void:
		var s: float = r * 1.48
		var rect := Rect2(center - Vector2(s * 0.5, s * 0.5), Vector2(s, s))
		canvas.draw_rect(rect, Color(col.r, col.g, col.b, 0.24), true)
		canvas.draw_rect(rect, col, false, 1.7)
		var off: float = s * 0.24
		var dr: float = maxf(1.3, r * 0.14)
		canvas.draw_circle(center, dr, col)
		canvas.draw_circle(center + Vector2(-off, -off), dr, col)
		canvas.draw_circle(center + Vector2(off, -off), dr, col)
		canvas.draw_circle(center + Vector2(-off, off), dr, col)
		canvas.draw_circle(center + Vector2(off, off), dr, col)

	static func draw_shield(canvas: CanvasItem, center: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array([
			center + Vector2(0.0, -r * 0.88),
			center + Vector2(r * 0.78, -r * 0.52),
			center + Vector2(r * 0.66, r * 0.22),
			center + Vector2(0.0, r * 0.90),
			center + Vector2(-r * 0.66, r * 0.22),
			center + Vector2(-r * 0.78, -r * 0.52),
		])
		canvas.draw_colored_polygon(pts, Color(col.r, col.g, col.b, 0.32))
		var loop := pts.duplicate()
		loop.append(pts[0])
		canvas.draw_polyline(loop, col, 1.6, true)
		draw_check(canvas, center + Vector2(0.0, r * 0.04), r * 0.46, Color(0.98, 0.99, 1.0), 1.8)

	static func draw_wings(canvas: CanvasItem, center: Vector2, r: float, col: Color) -> void:
		var hi: Color = col.lightened(0.36)
		var lw := PackedVector2Array([
			center + Vector2(-r * 0.18, r * 0.12),
			center + Vector2(-r * 1.18, -r * 0.52),
			center + Vector2(-r * 0.94, r * 0.04),
			center + Vector2(-r * 0.58, r * 0.42),
		])
		var rw := PackedVector2Array([
			center + Vector2(r * 0.18, r * 0.12),
			center + Vector2(r * 1.18, -r * 0.52),
			center + Vector2(r * 0.94, r * 0.04),
			center + Vector2(r * 0.58, r * 0.42),
		])
		canvas.draw_colored_polygon(lw, col)
		canvas.draw_colored_polygon(rw, col)
		var gem := PackedVector2Array([
			center + Vector2(0.0, -r * 0.48),
			center + Vector2(r * 0.32, r * 0.08),
			center + Vector2(0.0, r * 0.56),
			center + Vector2(-r * 0.32, r * 0.08),
		])
		canvas.draw_colored_polygon(gem, hi)

	static func draw_pencil(canvas: CanvasItem, center: Vector2, r: float, col: Color) -> void:
		var p1: Vector2 = center + Vector2(-r * 0.62, r * 0.62)
		var p2: Vector2 = center + Vector2(r * 0.58, -r * 0.58)
		canvas.draw_line(p1, p2, col, 2.2, true)
		var tip := PackedVector2Array([
			p1 + Vector2(-r * 0.14, r * 0.14),
			p1 + Vector2(r * 0.24, -r * 0.02),
			p1 + Vector2(r * 0.02, -r * 0.24),
		])
		canvas.draw_colored_polygon(tip, col.lightened(0.25))

	static func draw_double_chevron(canvas: CanvasItem, center: Vector2, r: float, dir: float, col: Color) -> void:
		var offs: Array = [-r * 0.30, r * 0.26]
		for ox in offs:
			var cx: float = center.x + float(ox)
			canvas.draw_line(Vector2(cx - dir * r * 0.28, center.y - r * 0.54), Vector2(cx + dir * r * 0.26, center.y), col, 2.5, true)
			canvas.draw_line(Vector2(cx + dir * r * 0.26, center.y), Vector2(cx - dir * r * 0.28, center.y + r * 0.54), col, 2.5, true)

	static func draw_wave_bolt(canvas: CanvasItem, center: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array([
			center + Vector2(r * 0.14, -r * 0.84),
			center + Vector2(-r * 0.56, r * 0.08),
			center + Vector2(-r * 0.02, r * 0.08),
			center + Vector2(-r * 0.20, r * 0.86),
			center + Vector2(r * 0.58, -r * 0.10),
			center + Vector2(r * 0.04, -r * 0.10),
		])
		canvas.draw_colored_polygon(pts, col)


# =========================================================================
# IKON VEKTOR RINGAN
# =========================================================================
class VectorIcon extends Control:
	var kind: String = "star"
	var accent: Color = Color(1.0, 1.0, 1.0)
	var accent_hi: Color = Color(1.0, 0.96, 0.72)

	func _init(icon_kind: String, col: Color, sz: Vector2 = Vector2(20, 20), hi: Color = Color(1.0, 0.96, 0.72)) -> void:
		kind = icon_kind
		accent = col
		accent_hi = hi
		custom_minimum_size = sz
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_accent(col: Color) -> void:
		accent = col
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.44
		if kind == "back":
			draw_circle(c, r * 0.98, Color(accent.r, accent.g, accent.b, 0.22))
			draw_arc(c, r * 0.98, 0.0, TAU, 22, Color(accent.r, accent.g, accent.b, 0.86), 1.6, true)
			Gfx.draw_double_chevron(self, c, r * 0.62, -1.0, Color(0.96, 0.99, 1.0))
		elif kind == "chevron_r":
			Gfx.draw_double_chevron(self, c, r * 0.72, 1.0, accent)
		elif kind == "crown":
			Gfx.draw_crown(self, c, r, accent, accent_hi)
		elif kind == "trophy":
			Gfx.draw_trophy(self, c, r, accent)
		elif kind == "gem":
			Gfx.draw_gem(self, c, r, accent)
		elif kind == "check":
			Gfx.draw_check(self, c, r, accent, 2.5)
		elif kind == "lock":
			Gfx.draw_lock(self, c, r, accent)
		elif kind == "dice":
			Gfx.draw_dice(self, c, r, accent)
		elif kind == "shield":
			Gfx.draw_shield(self, c, r, accent)
		elif kind == "pencil":
			Gfx.draw_pencil(self, c, r, accent)
		elif kind == "wings":
			Gfx.draw_wings(self, c, r * 0.96, accent)
		elif kind == "gear":
			for gi in range(8):
				var ga: float = TAU * float(gi) / 8.0
				draw_line(c + Vector2(cos(ga), sin(ga)) * r * 0.78, c + Vector2(cos(ga), sin(ga)) * r * 1.18, accent, 2.6, true)
			draw_arc(c, r * 0.78, 0.0, TAU, 24, accent, 2.6, true)
			draw_circle(c, r * 0.30, accent)
		elif kind == "wave":
			Gfx.draw_wave_bolt(self, c, r, accent)
		elif kind == "dot":
			draw_circle(c, r * 0.84, Color(accent.r, accent.g, accent.b, 0.28))
			draw_circle(c, r * 0.50, accent)
		elif kind == "hexcoin":
			var hex := Gfx.hex_poly(c, r * 0.96, -30.0)
			var loop := hex.duplicate()
			loop.append(hex[0])
			draw_colored_polygon(hex, Color(accent.r, accent.g, accent.b, 0.24))
			draw_polyline(loop, accent, 1.6, true)
			Gfx.draw_star5(self, c, r * 0.48, accent_hi)
		else:
			Gfx.draw_star5(self, c, r, accent)


# =========================================================================
# TOMBOL AKSI CYBER CHAMFERED (Cyan / Violet / Emerald / Gold CTA)
# =========================================================================
class CyberActionBtn extends Button:
	var accent: Color = NEON
	var left_icon: String = ""
	var right_icon: String = ""
	var label_text: String = ""
	var font_sz: int = 14
	var is_gold_cta: bool = false
	var _lbl: Label = null

	func _init(
		txt: String,
		col: Color,
		l_ico: String = "",
		sz: Vector2 = Vector2(130, 44),
		fsize: int = 14,
		gold_cta: bool = false,
		r_ico: String = ""
	) -> void:
		label_text = txt
		accent = col
		left_icon = l_ico
		right_icon = r_ico
		font_sz = fsize
		is_gold_cta = gold_cta
		custom_minimum_size = sz
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		text = ""

		var base_c: Color = ToonStyle.kind_color("gold") if is_gold_cta else (
			ToonStyle.kind_color("green") if col == EMERALD else (
			ToonStyle.kind_color("orange") if col == COPPER else (
			ToonStyle.kind_color("blue") if (col == NEON or col == AQUA) else col)))
		add_theme_stylebox_override("normal", ToonStyle.btn_box(base_c, 18, false, 10.0))
		add_theme_stylebox_override("hover", ToonStyle.btn_box(base_c.lightened(0.08), 18, false, 10.0))
		add_theme_stylebox_override("pressed", ToonStyle.btn_box(base_c.darkened(0.06), 18, true, 10.0))
		add_theme_stylebox_override("disabled", ToonStyle.btn_box(ToonStyle.kind_color("slate"), 18, false, 10.0))
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())

		var hb := HBoxContainer.new()
		hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 7)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hb)

		var text_col: Color = ToonStyle.INK_BLUE if is_gold_cta else Color(1.0, 1.0, 1.0)
		var out_sz: int = 2 if is_gold_cta else 4

		if left_icon != "":
			var ic_col: Color = text_col if is_gold_cta else Color(1.0, 1.0, 1.0)
			var ic_sz: Vector2 = Vector2(20, 20) if left_icon == "back" else Vector2(16, 16)
			hb.add_child(VectorIcon.new(left_icon, ic_col, ic_sz))

		_lbl = UiTheme.label(label_text, font_sz, text_col, out_sz)
		_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(_lbl)

		if right_icon != "":
			hb.add_child(VectorIcon.new(right_icon, text_col, Vector2(16, 16)))


# =========================================================================
# BANNER HEADER TENGAH: PROFIL & AVATAR PEMAIN
# =========================================================================
class CyberHeaderBanner extends CenterContainer:
	func _init() -> void:
		custom_minimum_size = Vector2(360, 56)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(ToonKit.title_plate("PROFIL & AVATAR PEMAIN", 22))


class HeaderStatusPill extends PanelContainer:
	var _rank_lbl: Label = null
	var _coin_lbl: Label = null

	func _init() -> void:
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_theme_stylebox_override("panel", ToonStyle.with_margins(
			ToonStyle.sbox(ToonStyle.PANEL_DEEP, 18, ToonStyle.GOLD, 3, 5, 4), 14.0, 6.0, 14.0, 8.0))

		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 10)
		add_child(hb)

		var c1 := HBoxContainer.new()
		c1.alignment = BoxContainer.ALIGNMENT_CENTER
		c1.add_theme_constant_override("separation", 5)
		hb.add_child(c1)
		c1.add_child(VectorIcon.new("gem", MAGENTA.lightened(0.18), Vector2(16, 16)))
		_rank_lbl = UiTheme.label("LV.1 · ROOKIE", 12, Color(0.95, 0.98, 1.0), 3)
		c1.add_child(_rank_lbl)

		var sep := ColorRect.new()
		sep.custom_minimum_size = Vector2(1.5, 18)
		sep.color = Color(NEON.r, NEON.g, NEON.b, 0.45)
		hb.add_child(sep)

		var c2 := HBoxContainer.new()
		c2.alignment = BoxContainer.ALIGNMENT_CENTER
		c2.add_theme_constant_override("separation", 5)
		hb.add_child(c2)
		c2.add_child(VectorIcon.new("hexcoin", GOLD, Vector2(17, 17)))
		_coin_lbl = UiTheme.label("0", 13, Color(1.0, 0.93, 0.65), 3)
		c2.add_child(_coin_lbl)

	func set_data(rank_txt: String, coin_txt: String) -> void:
		if _rank_lbl != null:
			_rank_lbl.text = rank_txt
		if _coin_lbl != null:
			_coin_lbl.text = coin_txt



class GearBtn extends Button:
	func _init() -> void:
		custom_minimum_size = Vector2(50, 50)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var n_sb := ToonStyle.sbox(ToonStyle.PANEL_BLUE, 25, ToonStyle.GOLD, 3, 5, 4)
		var h_sb := ToonStyle.sbox(ToonStyle.PANEL_LIGHT, 25, Color(1, 1, 1), 3, 5, 4)
		var p_sb := ToonStyle.sbox(ToonStyle.PANEL_DEEP, 25, ToonStyle.GOLD, 3, 3, 2)
		add_theme_stylebox_override("normal", n_sb)
		add_theme_stylebox_override("hover", h_sb)
		add_theme_stylebox_override("pressed", p_sb)
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		add_theme_stylebox_override("disabled", n_sb)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 12.0 or h < 12.0:
			return
		var c: Vector2 = size * 0.5
		var r: float = minf(w, h) * 0.23
		var col: Color = Color(1.0, 1.0, 1.0)
		for gi in range(8):
			var ga: float = TAU * float(gi) / 8.0
			draw_line(c + Vector2(cos(ga), sin(ga)) * r * 1.0, c + Vector2(cos(ga), sin(ga)) * r * 1.48, col, 3.0, true)
		draw_arc(c, r, 0.0, TAU, 24, col, 3.0, true)
		draw_circle(c, r * 0.36, col)


class HudFrame extends PanelContainer:
	func _init(pad_x: int = 16, pad_y: int = 14) -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		add_theme_stylebox_override("panel", EsportsStyle.with_margins(
			EsportsStyle.panel_box(EsportsStyle.CYAN, 12, float(pad_x)),
			float(pad_x), float(pad_y), float(pad_x), float(pad_y)
		))


# =========================================================================
# PREVIEW AVATAR BESAR DENGAN CINCIN RADAR NEON
# =========================================================================
class AvatarPreviewRing extends Control:
	var frame_col: Color = NEON
	var _clip_panel: PanelContainer = null
	var _tex: TextureRect = null

	func _init() -> void:
		custom_minimum_size = Vector2(86, 86)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

		_clip_panel = PanelContainer.new()
		_clip_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_clip_panel.offset_left = 8
		_clip_panel.offset_top = 8
		_clip_panel.offset_right = -8
		_clip_panel.offset_bottom = -8
		_clip_panel.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
		_clip_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.11, 0.24, 1.0)
		sb.set_corner_radius_all(36)
		_clip_panel.add_theme_stylebox_override("panel", sb)
		add_child(_clip_panel)

		_tex = TextureRect.new()
		_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_clip_panel.add_child(_tex)

	func set_avatar(tex: Texture2D, col: Color) -> void:
		frame_col = col
		if _tex != null:
			_tex.texture = tex
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.5 - 4.0
		# Glow berlapis
		draw_arc(c, r - 3.0, 0.0, TAU, 48, Color(frame_col.r, frame_col.g, frame_col.b, 0.22), 10.0, true)
		draw_arc(c, r - 4.0, 0.0, TAU, 48, frame_col, 3.2, true)
		draw_arc(c, r - 7.5, 0.0, TAU, 44, Color(1.0, 1.0, 1.0, 0.55), 1.3, true)
		# Busur HUD luar terputus
		for k in range(4):
			var base_a: float = float(k) * PI * 0.5 - 0.36
			draw_arc(c, r + 1.5, base_a, base_a + 0.72, 12, Color(frame_col.r, frame_col.g, frame_col.b, 0.78), 2.0, true)
		# Aksen titik emas atas & bawah
		draw_circle(Vector2(c.x, c.y - r + 1.0), 3.0, GOLD)
		draw_circle(Vector2(c.x, c.y + r - 1.0), 3.0, GOLD)


class HeroShowcase extends Control:
	var frame_col: Color = GOLD
	var cam: Camera3D = null
	var pivot: Node3D = null
	var pedestal_mat: StandardMaterial3D = null
	var svp: SubViewport = null

	func _init() -> void:
		custom_minimum_size = Vector2(205, 174)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

		var svc := SubViewportContainer.new()
		svc.anchor_left = 0.02
		svc.anchor_right = 0.98
		svc.anchor_top = 0.0
		svc.anchor_bottom = 0.92
		svc.stretch = true
		svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(svc)

		svp = SubViewport.new()
		svp.transparent_bg = true
		svp.own_world_3d = true
		svp.msaa_3d = Viewport.MSAA_DISABLED
		svp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		svc.add_child(svp)

		var stage := Node3D.new()
		svp.add_child(stage)

		cam = Camera3D.new()
		cam.position = Vector3(0.0, 1.08, 2.55)
		cam.fov = 36.0
		stage.add_child(cam)

		var key_l := DirectionalLight3D.new()
		key_l.rotation_degrees = Vector3(-36.0, 34.0, 0.0)
		key_l.light_energy = 1.75
		stage.add_child(key_l)

		var rim_l := DirectionalLight3D.new()
		rim_l.rotation_degrees = Vector3(-16.0, -145.0, 0.0)
		rim_l.light_color = Color(0.42, 0.88, 1.0)
		rim_l.light_energy = 1.15
		stage.add_child(rim_l)

		var fill_l := DirectionalLight3D.new()
		fill_l.rotation_degrees = Vector3(12.0, -45.0, 0.0)
		fill_l.light_color = Color(1.0, 0.90, 0.72)
		fill_l.light_energy = 0.55
		stage.add_child(fill_l)

		var env := Environment.new()
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.62, 0.74, 0.94)
		env.ambient_light_energy = 1.05
		var we := WorldEnvironment.new()
		we.environment = env
		stage.add_child(we)

		var ped := MeshInstance3D.new()
		var pcm := CylinderMesh.new()
		pcm.top_radius = 0.66
		pcm.bottom_radius = 0.76
		pcm.height = 0.11
		ped.mesh = pcm
		ped.position = Vector3(0.0, -0.055, 0.0)
		pedestal_mat = StandardMaterial3D.new()
		pedestal_mat.albedo_color = Color(0.10, 0.24, 0.54)
		pedestal_mat.metallic = 0.62
		pedestal_mat.roughness = 0.22
		pedestal_mat.emission_enabled = true
		pedestal_mat.emission = NEON
		pedestal_mat.emission_energy_multiplier = 0.65
		ped.material_override = pedestal_mat
		stage.add_child(ped)

		pivot = Node3D.new()
		stage.add_child(pivot)

	func set_avatar(_tex: Texture2D, col: Color) -> void:
		frame_col = col
		queue_redraw()

	func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
		var pts := PackedVector2Array()
		for i in range(48):
			var a: float = TAU * float(i) / 48.0
			pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
		draw_colored_polygon(pts, col)

	func _sparkle(c: Vector2, r: float, col: Color) -> void:
		var pts := PackedVector2Array([
			c + Vector2(0, -r), c + Vector2(r * 0.28, -r * 0.28), c + Vector2(r, 0), c + Vector2(r * 0.28, r * 0.28),
			c + Vector2(0, r), c + Vector2(-r * 0.28, r * 0.28), c + Vector2(-r, 0), c + Vector2(-r * 0.28, -r * 0.28)])
		draw_colored_polygon(pts, col)

	func _draw() -> void:
		var cx: float = size.x * 0.5
		var base_y: float = size.y * 0.88
		var rx: float = size.x * 0.46
		# Sorotan cahaya belakang pion 3D (radiant spotlight modern)
		var spot_c := Vector2(cx, size.y * 0.46)
		for i in range(4):
			var r_s: float = size.x * (0.48 - float(i) * 0.08)
			var a_s: float = 0.06 + float(i) * 0.035
			draw_circle(spot_c, r_s, Color(0.32, 0.74, 1.0, a_s))
		draw_circle(spot_c, size.x * 0.22, Color(frame_col.r, frame_col.g, frame_col.b, 0.14))
		# Cahaya lantai & podium bertingkat (biru + rim emas)
		_ellipse(Vector2(cx, base_y + 4.0), rx * 1.12, 24.0, Color(0.30, 0.72, 1.0, 0.30))
		_ellipse(Vector2(cx, base_y + 8.0), rx, 18.0, Color(0.03, 0.09, 0.30, 0.55))
		_ellipse(Vector2(cx, base_y), rx * 0.96, 17.0, Color(0.10, 0.28, 0.74, 1.0))
		_ellipse(Vector2(cx, base_y - 4.0), rx * 0.88, 14.0, Color(0.20, 0.46, 0.96, 1.0))
		var ring := PackedVector2Array()
		for i in range(49):
			var a: float = TAU * float(i) / 48.0
			ring.append(Vector2(cx, base_y - 4.0) + Vector2(cos(a) * rx * 0.88, sin(a) * 14.0))
		draw_polyline(ring, Color(1.0, 0.82, 0.22, 0.95), 3.0, true)
		# Bintang kilau
		_sparkle(Vector2(size.x * 0.04, size.y * 0.30), 11.0, Color(1.0, 0.86, 0.30, 0.95))
		_sparkle(Vector2(size.x * 0.96, size.y * 0.18), 14.0, Color(1.0, 0.86, 0.30, 0.95))
		_sparkle(Vector2(size.x * 0.95, size.y * 0.62), 8.0, Color(1.0, 1.0, 1.0, 0.85))
		_sparkle(Vector2(size.x * 0.05, size.y * 0.70), 8.0, Color(1.0, 1.0, 1.0, 0.85))


# =========================================================================
# LENCANA STATUS IDENTITAS (RARITY / TERBUKA)
# =========================================================================
class StatusBadgePill extends PanelContainer:
	var accent: Color = NEON
	var _ico: VectorIcon = null
	var _lbl: Label = null

	func _init(ico_kind: String, txt: String, col: Color) -> void:
		accent = col
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_apply_sb()

		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 5)
		add_child(hb)

		_ico = VectorIcon.new(ico_kind, col.lightened(0.25), Vector2(13, 13))
		hb.add_child(_ico)
		_lbl = UiTheme.label(txt, 11, Color(1.0, 1.0, 1.0), 3)
		hb.add_child(_lbl)

	func _apply_sb() -> void:
		add_theme_stylebox_override("panel", ToonStyle.with_margins(
			ToonStyle.sbox(Color(0.09, 0.34, 0.80), 14, ToonStyle.GOLD, 2, 4, 2), 9.0, 3.0, 9.0, 4.0))

	func set_badge(txt: String, col: Color) -> void:
		accent = col
		if _ico != null:
			_ico.set_accent(col.lightened(0.25))
		if _lbl != null:
			_lbl.text = txt
		_apply_sb()


class StatHudTile extends PanelContainer:
	var accent: Color = GOLD
	var _val_lbl: Label = null

	func _init(ico_kind: String, title_txt: String, val_txt: String, col: Color) -> void:
		accent = col
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_theme_stylebox_override("panel", ToonStyle.with_margins(
			ToonStyle.card_box(16), 10.0, 7.0, 10.0, 8.0))

		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 2)
		add_child(vb)

		var top := HBoxContainer.new()
		top.alignment = BoxContainer.ALIGNMENT_CENTER
		top.add_theme_constant_override("separation", 5)
		vb.add_child(top)
		top.add_child(VectorIcon.new(ico_kind, col.lightened(0.2), Vector2(14, 14)))
		var tl := UiTheme.label(title_txt, 10, ToonStyle.TEXT_SOFT, 2)
		top.add_child(tl)

		_val_lbl = UiTheme.label(val_txt, 17, Color(1.0, 0.92, 0.42), 4)
		vb.add_child(_val_lbl)

	func set_value(v: String) -> void:
		if _val_lbl != null:
			_val_lbl.text = v


class TeamColorTile extends Button:
	signal selected(idx: int)
	var team_idx: int = 0
	var team_col: Color = NEON
	var is_active: bool = false
	var _lbl: Label = null

	func _init(idx: int, nm: String, col: Color) -> void:
		team_idx = idx
		team_col = col
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 38)
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		text = ""

		var vb := HBoxContainer.new()
		vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 6)
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(vb)

		vb.add_child(VectorIcon.new("crown", Color(1.0, 1.0, 1.0), Vector2(15, 13)))
		_lbl = UiTheme.label(nm, 13, Color(1.0, 1.0, 1.0), 4)
		_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(_lbl)

		pressed.connect(func(): selected.emit(team_idx))
		set_active(false)

	func set_active(active: bool) -> void:
		is_active = active
		var base: Color = team_col if active else team_col.darkened(0.28)
		var sb := ToonStyle.btn_box(base, 16, false, 6.0)
		if active:
			sb.border_color = Color(1, 1, 1)
			sb.set_border_width_all(4)
			sb.border_width_bottom = 7
		add_theme_stylebox_override("normal", sb)
		add_theme_stylebox_override("hover", ToonStyle.btn_box(base.lightened(0.08), 16, false, 6.0))
		add_theme_stylebox_override("pressed", ToonStyle.btn_box(base.darkened(0.06), 16, true, 6.0))
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())


class HexTabBtn extends Button:
	var accent: Color = GOLD
	var is_active: bool = false
	var _crown: VectorIcon = null
	var _lbl: Label = null

	func _init(txt: String, col: Color) -> void:
		accent = col
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 46)
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		text = ""

		var hb := HBoxContainer.new()
		hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 6)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hb)

		_crown = VectorIcon.new("crown", ToonStyle.INK_BLUE, Vector2(16, 14))
		_crown.visible = false
		hb.add_child(_crown)

		_lbl = UiTheme.label(txt, 14, Color(1.0, 1.0, 1.0), 3)
		_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(_lbl)

		set_active(false)

	func set_active(active: bool) -> void:
		is_active = active
		if _crown != null:
			_crown.visible = active
		var base: Color = ToonStyle.kind_color("gold") if active else Color(0.14, 0.32, 0.70)
		var sb := ToonStyle.btn_box(base, 18, false, 8.0)
		if active:
			sb.border_color = Color(1, 1, 1)
			sb.set_border_width_all(4)
			sb.border_width_bottom = 7
		add_theme_stylebox_override("normal", sb)
		add_theme_stylebox_override("hover", ToonStyle.btn_box(base.lightened(0.08), 18, false, 8.0))
		add_theme_stylebox_override("pressed", ToonStyle.btn_box(base.darkened(0.06), 18, true, 8.0))
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		if _lbl != null:
			_lbl.add_theme_color_override("font_color", ToonStyle.INK_BLUE if active else Color(0.92, 0.96, 1.0))


class FrameChipBtn extends Button:
	var frame_col: Color = NEON
	var is_active: bool = false
	var _lbl: Label = null

	func _init(txt: String, col: Color) -> void:
		frame_col = col
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 36)
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		text = ""

		var hb := HBoxContainer.new()
		hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 5)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hb)

		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(10, 10)
		dot.color = col
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(dot)

		_lbl = UiTheme.label(txt, 11, Color(1.0, 1.0, 1.0), 2)
		_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(_lbl)

		set_active(false)

	func set_active(active: bool) -> void:
		is_active = active
		var sb := ToonStyle.sbox(
			Color(0.14, 0.36, 0.84) if active else ToonStyle.PANEL_DEEP,
			12,
			Color(1, 1, 1) if active else frame_col,
			3 if active else 2,
			4 if active else 3,
			2
		)
		add_theme_stylebox_override("normal", sb)
		add_theme_stylebox_override("hover", sb)
		add_theme_stylebox_override("pressed", sb)
		add_theme_stylebox_override("focus", StyleBoxEmpty.new())


class AvatarCardOverlay extends Control:
	var rarity_col: Color = NEON
	var star_count: int = 1
	var is_unlocked: bool = true
	var is_selected: bool = false

	func _init(rcol: Color, stars: int, unlocked: bool) -> void:
		rarity_col = rcol
		star_count = stars
		is_unlocked = unlocked
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_selected(sel: bool) -> void:
		is_selected = sel
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 18.0 or h < 18.0:
			return
		var cut: float = 10.0
		var poly := Gfx.chamfer_poly(w, h, cut, 2.0, 0.0)
		var loop := poly.duplicate()
		loop.append(poly[0])

		# Kartu biru emboss: bayangan bawah tebal + list emas + sorot dalam (rarity hanya penanda sudut kiri atas)
		var dn := PackedVector2Array()
		for pt in loop:
			dn.append(pt + Vector2(0.0, 3.0))
		draw_polyline(dn, Color(0.01, 0.07, 0.30, 0.60), 5.0, true)
		var gold_a: Color = Color(1.0, 0.82, 0.24, 0.96) if is_unlocked else Color(0.66, 0.54, 0.26, 0.62)
		if is_selected:
			draw_polyline(loop, Color(GOLD.r, GOLD.g, GOLD.b, 0.42), 9.0, true)
			draw_polyline(loop, Color(1.0, 0.92, 0.46), 3.4, true)
		else:
			draw_polyline(loop, gold_a, 2.4, true)
		var inner := Gfx.chamfer_poly(w, h, cut, 6.0, 0.0)
		var inner_loop := inner.duplicate()
		inner_loop.append(inner[0])
		draw_polyline(inner_loop, Color(0.62, 0.84, 1.0, 0.34 if is_unlocked else 0.12), 1.2, true)
		if is_unlocked:
			draw_colored_polygon(PackedVector2Array([Vector2(cut + 3.0, 4.0), Vector2(cut + 22.0, 4.0), Vector2(cut + 8.0, 12.0)]), Color(rarity_col.r, rarity_col.g, rarity_col.b, 0.95))

		# Bintang rarity di bagian bawah kartu
		var star_y: float = h - 11.0
		var star_r: float = 4.6
		var gap: float = 11.0
		var total_w: float = float(star_count - 1) * gap
		var start_x: float = w * 0.5 - total_w * 0.5
		var star_col: Color = GOLD if is_unlocked else Color(0.46, 0.54, 0.66, 0.75)
		for i in range(star_count):
			Gfx.draw_star5(self, Vector2(start_x + float(i) * gap, star_y), star_r, star_col)

		# Lencana centang emas kanan atas bila terpilih
		if is_selected:
			var bc := Vector2(w - 15.0, 15.0)
			draw_circle(bc, 11.0, Color(GOLD.r, GOLD.g, GOLD.b, 0.35))
			draw_circle(bc, 8.8, GOLD)
			draw_arc(bc, 8.8, 0.0, TAU, 20, Color(1.0, 0.97, 0.78), 1.5, true)
			Gfx.draw_check(self, bc, 5.2, Color(0.12, 0.06, 0.01), 2.2)


# =========================================================================
# KARTU AVATAR GRID 5×2
# =========================================================================
class AvatarCardTile extends Button:
	signal tapped

	var _overlay: AvatarCardOverlay = null
	var _press_pos: Vector2 = Vector2.ZERO
	var _was_dragged: bool = false

	func _init(aid: String, aname: String, rar: String, rcol: Color, unlocked: bool, gtag: String) -> void:
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 120)
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		text = ""

		var emp := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", emp)
		add_theme_stylebox_override("hover", emp)
		add_theme_stylebox_override("pressed", emp)
		add_theme_stylebox_override("disabled", emp)
		add_theme_stylebox_override("focus", emp)

		# Container potret terklip ringan (clip_contents jauh lebih cepat daripada CLIP_CHILDREN_AND_DRAW di GPU mobile)
		var clip := PanelContainer.new()
		clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		clip.offset_left = 3
		clip.offset_top = 3
		clip.offset_right = -3
		clip.offset_bottom = -3
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var clip_sb := StyleBoxFlat.new()
		clip_sb.bg_color = Color(0.09, 0.32, 0.76, 1.0) if unlocked else Color(0.05, 0.17, 0.44, 0.96)
		clip_sb.set_corner_radius_all(8)
		clip.add_theme_stylebox_override("panel", clip_sb)
		add_child(clip)

		# Wrapper Control biasa di dalam PanelContainer agar anchor/offset anak tidak ditimpa penuh oleh Container
		var layer := Control.new()
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(layer)

		# Foto avatar tampil cerah & penuh di area atas (bebas dari scrim & teks)
		var tex := TextureRect.new()
		tex.texture = AvatarCatalog.load_avatar(aid)
		tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tex.offset_bottom = -34
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not unlocked:
			tex.modulate = Color(0.32, 0.38, 0.50, 0.82)
		layer.add_child(tex)

		# Strip footer gelap khusus di bagian bawah untuk judul & bintang rarity
		var scrim := ColorRect.new()
		scrim.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		scrim.offset_top = -34
		scrim.offset_bottom = 0
		scrim.color = Color(0.03, 0.07, 0.16, 0.94)
		scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(scrim)

		# Overlay gembok bila terkunci (hanya menutupi area foto)
		if not unlocked:
			var veil := ColorRect.new()
			veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			veil.offset_bottom = -34
			veil.color = Color(0.02, 0.04, 0.10, 0.36)
			veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
			layer.add_child(veil)

			var lock_cc := CenterContainer.new()
			lock_cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			lock_cc.offset_bottom = -34
			lock_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			layer.add_child(lock_cc)

			var lvb := VBoxContainer.new()
			lvb.alignment = BoxContainer.ALIGNMENT_CENTER
			lvb.add_theme_constant_override("separation", 4)
			lvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lock_cc.add_child(lvb)

			var lock_ico := VectorIcon.new("lock", Color(0.84, 0.92, 1.0), Vector2(24, 24))
			lvb.add_child(lock_ico)

			var tag_pn := PanelContainer.new()
			tag_pn.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var tsb := StyleBoxFlat.new()
			tsb.bg_color = Color(0.12, 0.08, 0.02, 0.92)
			tsb.border_color = GOLD
			tsb.set_border_width_all(1)
			tsb.set_corner_radius_all(6)
			tsb.content_margin_left = 6
			tsb.content_margin_right = 6
			tsb.content_margin_top = 2
			tsb.content_margin_bottom = 2
			tag_pn.add_theme_stylebox_override("panel", tsb)
			lvb.add_child(tag_pn)

			var tag_lbl := UiTheme.label(gtag, 9, GOLD, 2)
			tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tag_pn.add_child(tag_lbl)

		# Nama avatar rapi di bagian bawah (tepat di atas bintang rarity)
		var nl := UiTheme.label(aname.to_upper(), 10, Color(0.98, 0.99, 1.0) if unlocked else Color(0.68, 0.76, 0.88), 3)
		nl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		nl.offset_left = 4
		nl.offset_right = -4
		nl.offset_top = -33
		nl.offset_bottom = -15
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(nl)

		var stars: int = 1
		if rar == "RARE":
			stars = 2
		elif rar == "EPIC":
			stars = 3
		elif rar == "LEGEND":
			stars = 5

		_overlay = AvatarCardOverlay.new(rcol, stars, unlocked)
		add_child(_overlay)

		pressed.connect(func():
			if not _was_dragged:
				tapped.emit()
		)

	func _find_scroll_parent() -> ScrollContainer:
		var n: Node = get_parent()
		while n != null:
			if n is ScrollContainer:
				return n as ScrollContainer
			n = n.get_parent()
		return null

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var te := event as InputEventScreenTouch
			if te.pressed:
				_press_pos = te.position
				_was_dragged = false
		elif event is InputEventScreenDrag:
			var de := event as InputEventScreenDrag
			if not _was_dragged and de.position.distance_to(_press_pos) > 8.0:
				_was_dragged = true
			if _was_dragged:
				var sc: ScrollContainer = _find_scroll_parent()
				if sc != null:
					sc.scroll_vertical = maxi(0, sc.scroll_vertical - int(round(de.relative.y)))
					accept_event()
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				_press_pos = mb.position
				_was_dragged = false
		elif event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
				if not _was_dragged and mm.position.distance_to(_press_pos) > 8.0:
					_was_dragged = true
				if _was_dragged:
					var sc: ScrollContainer = _find_scroll_parent()
					if sc != null:
						sc.scroll_vertical = maxi(0, sc.scroll_vertical - int(round(mm.relative.y)))
						accept_event()

	func set_selected(sel: bool) -> void:
		if _overlay != null:
			_overlay.set_selected(sel)


# =========================================================================
# KARTU KARAKTER PION 3D (.GLB)
# =========================================================================
class PawnCardTile extends Button:
	signal tapped

	var _overlay: AvatarCardOverlay = null
	var _press_pos: Vector2 = Vector2.ZERO
	var _was_dragged: bool = false

	func _init(info: Dictionary) -> void:
		var pname: String = String(info.get("name", "Pion 3D"))
		var rar: String = String(info.get("rarity", "COMMON")).to_upper()
		var installed: bool = bool(info.get("installed", false))
		var rcol: Color = AvatarCatalog.rarity_color(rar)

		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		custom_minimum_size = Vector2(0, 134)
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_PASS
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		text = ""

		var emp := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", emp)
		add_theme_stylebox_override("hover", emp)
		add_theme_stylebox_override("pressed", emp)
		add_theme_stylebox_override("disabled", emp)
		add_theme_stylebox_override("focus", emp)

		var clip := PanelContainer.new()
		clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		clip.offset_left = 3
		clip.offset_top = 3
		clip.offset_right = -3
		clip.offset_bottom = -3
		clip.clip_contents = true
		clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var clip_sb := StyleBoxFlat.new()
		clip_sb.bg_color = Color(0.09, 0.32, 0.76, 1.0) if installed else Color(0.05, 0.17, 0.44, 0.96)
		clip_sb.set_corner_radius_all(8)
		clip.add_theme_stylebox_override("panel", clip_sb)
		add_child(clip)

		var layer := Control.new()
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip.add_child(layer)

		var tex := TextureRect.new()
		tex.texture = PawnCatalog.load_thumb(info)
		tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tex.offset_bottom = -34
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not installed:
			tex.modulate = Color(0.45, 0.52, 0.65, 0.85)
		layer.add_child(tex)

		var scrim := ColorRect.new()
		scrim.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		scrim.offset_top = -34
		scrim.offset_bottom = 0
		scrim.color = Color(0.03, 0.07, 0.16, 0.94)
		scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(scrim)

		if not installed:
			var dl_cc := CenterContainer.new()
			dl_cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			dl_cc.offset_bottom = -34
			dl_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			layer.add_child(dl_cc)
			var dl_lbl := UiTheme.label("⬇ UNDUH DLC", 10, GOLD, 3)
			dl_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dl_cc.add_child(dl_lbl)

		var tile_star: String = " *" if String(info.get("source", "core")) == "dlc" else ""
		var nl := UiTheme.label(pname.to_upper() + tile_star, 10, Color(0.98, 0.99, 1.0), 3)
		nl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		nl.offset_left = 4
		nl.offset_right = -4
		nl.offset_top = -33
		nl.offset_bottom = -15
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(nl)

		var stars: int = 1
		if rar == "RARE":
			stars = 2
		elif rar == "EPIC":
			stars = 3
		elif rar == "LEGEND":
			stars = 5

		_overlay = AvatarCardOverlay.new(rcol, stars, installed)
		add_child(_overlay)
		pressed.connect(func():
			if not _was_dragged:
				tapped.emit()
		)

	func _find_scroll_parent() -> ScrollContainer:
		var n: Node = get_parent()
		while n != null:
			if n is ScrollContainer:
				return n as ScrollContainer
			n = n.get_parent()
		return null

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var te := event as InputEventScreenTouch
			if te.pressed:
				_press_pos = te.position
				_was_dragged = false
		elif event is InputEventScreenDrag:
			var de := event as InputEventScreenDrag
			if not _was_dragged and de.position.distance_to(_press_pos) > 8.0:
				_was_dragged = true
			if _was_dragged:
				var sc: ScrollContainer = _find_scroll_parent()
				if sc != null:
					sc.scroll_vertical = maxi(0, sc.scroll_vertical - int(round(de.relative.y)))
					accept_event()
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
				_press_pos = mb.position
				_was_dragged = false
		elif event is InputEventMouseMotion:
			var mm := event as InputEventMouseMotion
			if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
				if not _was_dragged and mm.position.distance_to(_press_pos) > 8.0:
					_was_dragged = true
				if _was_dragged:
					var sc: ScrollContainer = _find_scroll_parent()
					if sc != null:
						sc.scroll_vertical = maxi(0, sc.scroll_vertical - int(round(mm.relative.y)))
						accept_event()

	func set_selected(sel: bool) -> void:
		if _overlay != null:
			_overlay.set_selected(sel)


# =========================================================================
# LIFECYCLE & SINKRONISASI SERVER
# =========================================================================
func _ready() -> void:
	_sel_avatar = PlayerProfile.avatar_id()
	_sel_frame = PlayerProfile.frame_id()
	_sel_pawn = PlayerProfile.pawn_id()
	_sel_dice = PlayerProfile.dice_id()
	_sel_flag = PlayerProfile.flag_id()
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	_build_ui()
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc != null and rc.has_signal("profile_synced") and not rc.profile_synced.is_connected(_on_server_profile_synced):
		rc.profile_synced.connect(_on_server_profile_synced)
	if rc != null and rc.has_signal("profile_bootstrapped") and not rc.profile_bootstrapped.is_connected(_on_server_profile_bootstrapped):
		rc.profile_bootstrapped.connect(_on_server_profile_bootstrapped)
	var ga: Node = get_node_or_null("/root/GoogleAuth")
	if ga != null:
		if ga.has_signal("state_changed"):
			ga.connect("state_changed", _refresh_google_account)
		if ga.has_signal("sign_in_finished"):
			ga.connect("sign_in_finished", func(ok: bool, msg: String):
				_refresh_google_account()
				if _google_lbl != null and msg != "":
					_google_lbl.text = msg
					_google_lbl.add_theme_color_override("font_color", EMERALD if ok else GOLD)
			)
	if _pawn_preview_cam != null and _pawn_preview_cam.is_inside_tree():
		_pawn_preview_cam.look_at(Vector3(0.0, 0.70, 0.0), Vector3.UP)
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and dlc.has_signal("dlc_updated") and not dlc.dlc_updated.is_connected(_on_dlc_updated):
		dlc.dlc_updated.connect(_on_dlc_updated)
	refresh(_color_idx)


func _process(delta: float) -> void:
	var vis: bool = is_visible_in_tree()
	if _hero != null and _hero.svp != null:
		var want_mode: SubViewport.UpdateMode = SubViewport.UPDATE_ALWAYS if vis else SubViewport.UPDATE_DISABLED
		if _hero.svp.render_target_update_mode != want_mode:
			_hero.svp.render_target_update_mode = want_mode
	if vis and _pawn_preview_pivot != null and is_instance_valid(_pawn_preview_pivot):
		_pawn_preview_pivot.rotation.y += delta * 0.72


func _on_dlc_updated() -> void:
	_rebuild_pawn_grid()
	_refresh_pawn_preview(true)
	_rebuild_dice_cards()
	_rebuild_flag_cards()


func _sync_profile_online() -> void:
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc == null:
		return
	if rc.has_method("set_profile"):
		rc.set_profile(PlayerProfile.player_name(), _color_idx, _sel_avatar, _sel_frame)
	if rc.has_method("sync_profile_to_server"):
		if _save_status != null:
			_save_status.text = "Menyinkronkan profil ke server..."
			_save_status.add_theme_color_override("font_color", NEON)
		rc.sync_profile_to_server()


func _on_server_profile_synced(ok: bool, _pl: Dictionary) -> void:
	if _save_status == null:
		return
	if ok:
		_save_status.text = "Tersimpan & tersinkron ke server!"
		_save_status.add_theme_color_override("font_color", EMERALD)
	else:
		_save_status.text = "Tersimpan lokal (offline · akan sync saat online)"
		_save_status.add_theme_color_override("font_color", GOLD)


func _input_box_style(border_col: Color, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.18, 0.52, 0.98)
	sb.set_corner_radius_all(12)
	var focus_like: bool = border_col.is_equal_approx(GOLD)
	sb.border_color = Color(1.0, 0.90, 0.46) if focus_like else Color(1.0, 0.80, 0.22, 0.92)
	sb.border_width_left = bw
	sb.border_width_top = bw
	sb.border_width_right = bw
	sb.border_width_bottom = bw + 2
	sb.anti_aliasing = true
	sb.shadow_color = Color(0.01, 0.06, 0.28, 0.40)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


func _make_section_divider(title_txt: String) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 8)

	var l_line := ColorRect.new()
	l_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l_line.custom_minimum_size = Vector2(20, 1.5)
	l_line.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.45)
	hb.add_child(l_line)

	var lbl := UiTheme.label(title_txt, 12, GOLD, 3)
	LobbyKit.slant(lbl)
	hb.add_child(lbl)

	var r_line := ColorRect.new()
	r_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r_line.custom_minimum_size = Vector2(20, 1.5)
	r_line.color = Color(GOLD.r, GOLD.g, GOLD.b, 0.45)
	hb.add_child(r_line)
	return hb


# =========================================================================
# PEMBANGUNAN UI UTAMA
# =========================================================================
func _build_ui() -> void:
	# 1. Header Bar Pro Esports
	var head_panel := PanelContainer.new()
	head_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_panel.add_theme_stylebox_override("panel", EsportsStyle.header_bar_box(EsportsStyle.CYAN))
	add_child(head_panel)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head_panel.add_child(head)

	var back := Button.new()
	back.text = "← KEMBALI"
	back.custom_minimum_size = Vector2(132, 42)
	EsportsStyle.style_btn(back, "dark", 14, 10)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func(): back_requested.emit())
	head.add_child(back)

	var logo_wrap := CenterContainer.new()
	logo_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	logo_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/logo_header.png"):
		var logo_box := Control.new()
		logo_box.custom_minimum_size = Vector2(236, 68)
		logo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var logo_tex := TextureRect.new()
		logo_tex.texture = load("res://assets/logo_header.png") as Texture2D
		logo_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		logo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo_box.add_child(logo_tex)
		logo_wrap.add_child(logo_box)
	else:
		logo_wrap.add_child(ToonKit.logo(32))
	head.add_child(logo_wrap)

	var vp_pill: Array = ToonKit.wallet_pill("coin", 17)
	_hdr_vp_lbl = vp_pill[1] as Label
	_hdr_vp_lbl.text = "0 VP"
	head.add_child(vp_pill[0] as Control)
	var pts_pill: Array = ToonKit.wallet_pill("gem", 17)
	_hdr_pts_lbl = pts_pill[1] as Label
	_hdr_pts_lbl.text = "0 PTS"
	head.add_child(pts_pill[0] as Control)

	var gear := GearBtn.new()
	gear.pressed.connect(func(): settings_requested.emit())
	head.add_child(gear)

	# 2. Body 2 Kolom Full-Height
	var body := HBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	add_child(body)

	# ---------------- KOLOM KIRI: Identitas + Edit Nama + Statistik + Warna Tim + CTA ----------------
	var left := HudFrame.new(14, 12)
	left.size_flags_stretch_ratio = 0.86
	body.add_child(left)

	var left_outer := VBoxContainer.new()
	left_outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_outer.add_theme_constant_override("separation", 6)
	left.add_child(left_outer)

	var plate_wrap := CenterContainer.new()
	plate_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate_wrap.add_child(UiTheme.label("PLAYER PROFILE & LOADOUT", 15, EsportsStyle.GOLD, 2))
	left_outer.add_child(plate_wrap)

	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	left_scroll.follow_focus = false
	left_outer.add_child(left_scroll)
	_left_scroll = left_scroll

	var lv_pad := MarginContainer.new()
	lv_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv_pad.add_theme_constant_override("margin_top", 2)
	lv_pad.add_theme_constant_override("margin_bottom", 2)
	lv_pad.add_theme_constant_override("margin_right", 4)
	left_scroll.add_child(lv_pad)

	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 6)
	lv_pad.add_child(lv)

	# Kartu Identitas Atas (Panel Neon Rapi: Preview Avatar + Nama + UID + Rarity/Status)
	var top_card_panel := PanelContainer.new()
	top_card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tc_sb := StyleBoxFlat.new()
	tc_sb.bg_color = Color(0.05, 0.13, 0.28, 0.78)
	tc_sb.border_color = Color(0.24, 0.72, 1.0, 0.42)
	tc_sb.set_border_width_all(1)
	tc_sb.set_corner_radius_all(14)
	tc_sb.content_margin_left = 10
	tc_sb.content_margin_right = 10
	tc_sb.content_margin_top = 6
	tc_sb.content_margin_bottom = 6
	top_card_panel.add_theme_stylebox_override("panel", tc_sb)
	lv.add_child(top_card_panel)

	var top_card := HBoxContainer.new()
	top_card.alignment = BoxContainer.ALIGNMENT_CENTER
	top_card.add_theme_constant_override("separation", 10)
	top_card_panel.add_child(top_card)

	_avatar_preview = AvatarPreviewRing.new()
	top_card.add_child(_avatar_preview)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	info_col.add_theme_constant_override("separation", 3)
	top_card.add_child(info_col)

	var name_row := HBoxContainer.new()
	name_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	name_row.add_theme_constant_override("separation", 6)
	info_col.add_child(name_row)

	_name_display = UiTheme.label(PlayerProfile.player_name(), 20, Color(1.0, 1.0, 1.0), 4)
	_name_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name_display.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name_display.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(_name_display)
	name_row.add_child(VectorIcon.new("pencil", NEON.lightened(0.25), Vector2(14, 14)))

	var sub_uid_row := HBoxContainer.new()
	sub_uid_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	sub_uid_row.add_theme_constant_override("separation", 6)
	info_col.add_child(sub_uid_row)
	sub_uid_row.add_child(VectorIcon.new("star", NEON, Vector2(12, 12)))
	_avatar_title_lbl = UiTheme.label("Cyber Rookie", 12, Color(0.72, 0.92, 1.0), 2)
	_avatar_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_avatar_title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sub_uid_row.add_child(_avatar_title_lbl)
	var sep_dot := UiTheme.label("·", 12, Color(0.55, 0.72, 0.90), 1)
	sub_uid_row.add_child(sep_dot)
	_uid_lbl = UiTheme.label("UID: -", 11, Color(0.86, 0.94, 1.0), 2)
	sub_uid_row.add_child(_uid_lbl)
	var uid_btn := ToonKit.btn("SALIN", "blue", 10, Vector2(54, 21))
	uid_btn.pressed.connect(func():
		if _uid_copy != "":
			DisplayServer.clipboard_set(_uid_copy)
			if _save_status != null:
				_save_status.text = "✓ UID disalin"
	)
	sub_uid_row.add_child(uid_btn)

	var badge_row := HBoxContainer.new()
	badge_row.add_theme_constant_override("separation", 5)
	info_col.add_child(badge_row)
	_avatar_rarity_pill = StatusBadgePill.new("star", "COMMON", NEON)
	badge_row.add_child(_avatar_rarity_pill)
	_google_pill = StatusBadgePill.new("shield", "TAMU", Color(0.70, 0.82, 0.96))
	badge_row.add_child(_google_pill)
	_online_pill = StatusBadgePill.new("dot", "OFFLINE", Color(0.62, 0.66, 0.76))
	badge_row.add_child(_online_pill)
	_pawn_badge_pill = StatusBadgePill.new("crown", "BUDDY KLASIK", GOLD)
	badge_row.add_child(_pawn_badge_pill)

	# Panggung karakter (podium) + tombol cepat + warna tim
	var hero_row := HBoxContainer.new()
	hero_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero_row.add_theme_constant_override("separation", 10)
	lv.add_child(hero_row)

	_hero = HeroShowcase.new()
	_pawn_preview_cam = _hero.cam
	_pawn_preview_pivot = _hero.pivot
	_pawn_pedestal_mat = _hero.pedestal_mat
	hero_row.add_child(_hero)

	var side_col := VBoxContainer.new()
	side_col.custom_minimum_size = Vector2(215, 0)
	side_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side_col.alignment = BoxContainer.ALIGNMENT_CENTER
	side_col.add_theme_constant_override("separation", 6)
	hero_row.add_child(side_col)

	var name_edit_wrap := VBoxContainer.new()
	name_edit_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit_wrap.add_theme_constant_override("separation", 5)
	name_edit_wrap.visible = false

	var rename_btn := Button.new()
	rename_btn.text = "GANTI NAMA"
	rename_btn.focus_mode = Control.FOCUS_NONE
	rename_btn.custom_minimum_size = Vector2(0, 36)
	ToonStyle.style_button(rename_btn, Color(0.62, 0.30, 0.94), 14, 16, Color(1, 1, 1))
	rename_btn.pressed.connect(func():
		name_edit_wrap.visible = true
		if _name_input != null:
			_name_input.grab_focus()
			_name_input.select_all()
	)
	side_col.add_child(rename_btn)

	var col_hdr := UiTheme.label("WARNA PION & TIM", 11, GOLD, 2)
	col_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	side_col.add_child(col_hdr)

	var color_grid := GridContainer.new()
	color_grid.columns = 2
	color_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	color_grid.add_theme_constant_override("h_separation", 7)
	color_grid.add_theme_constant_override("v_separation", 7)
	side_col.add_child(color_grid)
	for i in range(TeamColors.NAMES.size()):
		var pal: Dictionary = TeamColors.palette(i)
		var nm: String = String(TeamColors.NAMES[i]).to_upper()
		var tile := TeamColorTile.new(i, nm, pal["main"])
		tile.selected.connect(func(ci: int):
			_color_idx = ci
			_refresh_colors()
			_refresh_pawn_preview(true)
			color_selected.emit(ci)
			_sync_profile_online()
		)
		color_grid.add_child(tile)
		_swatches[i] = tile

	# Bagian Ubah Nama Pemain (muncul saat klik GANTI NAMA agar layout utama bersih seperti contoh)
	lv.add_child(name_edit_wrap)
	name_edit_wrap.add_child(_make_section_divider("UBAH NAMA PEMAIN (MAKS %d KARAKTER)" % PlayerProfile.MAX_NAME))

	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 7)
	name_edit_wrap.add_child(input_row)

	_name_input = LineEdit.new()
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_input.custom_minimum_size = Vector2(0, 48)
	_name_input.max_length = PlayerProfile.MAX_NAME
	_name_input.placeholder_text = "Ketik nama kamu..."
	_name_input.text = PlayerProfile.player_name()
	_name_input.add_theme_font_size_override("font_size", 16)
	_name_input.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	_name_input.add_theme_color_override("font_placeholder_color", Color(0.54, 0.68, 0.84))
	_name_input.add_theme_stylebox_override("normal", _input_box_style(NEON, 2))
	_name_input.add_theme_stylebox_override("focus", _input_box_style(GOLD, 2))
	_name_input.text_submitted.connect(func(_t: String): _on_save_name())
	input_row.add_child(_name_input)

	var reroll_btn := CyberActionBtn.new("ACAK", VIOLET, "dice", Vector2(110, 48), 15, false)
	reroll_btn.pressed.connect(_on_reroll_profile)
	input_row.add_child(reroll_btn)

	var save_btn := CyberActionBtn.new("SIMPAN", EMERALD, "check", Vector2(124, 48), 15, false)
	save_btn.pressed.connect(_on_save_name)
	input_row.add_child(save_btn)

	_save_status = UiTheme.label("Avatar & nama otomatis tersimpan lokal", 11, Color(0.62, 0.78, 0.94), 2)
	_save_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lv.add_child(_save_status)



	_title_btn = Button.new()
	_title_btn.focus_mode = Control.FOCUS_NONE
	_title_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_btn.custom_minimum_size = Vector2(0, 30)
	_title_btn.add_theme_font_size_override("font_size", 11)
	_title_btn.add_theme_color_override("font_color", GOLD)
	_title_btn.text = "GELAR PROFIL: PEMULA DADU (1/8)"
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.09, 0.34, 0.80, 1.0)
	tsb.border_color = Color(1.0, 0.82, 0.24, 0.95)
	tsb.set_border_width_all(2)
	tsb.border_width_bottom = 3
	tsb.set_corner_radius_all(10)
	_title_btn.add_theme_stylebox_override("normal", tsb)
	var tsb_h := tsb.duplicate() as StyleBoxFlat
	tsb_h.bg_color = Color(0.16, 0.46, 0.94, 1.0)
	_title_btn.add_theme_stylebox_override("hover", tsb_h)
	_title_btn.add_theme_stylebox_override("pressed", tsb_h)
	_title_btn.pressed.connect(_on_cycle_profile_title)
	lv.add_child(_title_btn)

	# Bagian Akun Google (kartu horizontal ringkas agar seluruh panel muat tanpa scroll)
	var g_box := PanelContainer.new()
	g_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var google_sb: StyleBoxFlat = _input_box_style(NEON, 1)
	google_sb.content_margin_left = 10
	google_sb.content_margin_right = 10
	google_sb.content_margin_top = 7
	google_sb.content_margin_bottom = 7
	g_box.add_theme_stylebox_override("panel", google_sb)
	lv.add_child(g_box)
	var g_row := HBoxContainer.new()
	g_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_row.alignment = BoxContainer.ALIGNMENT_CENTER
	g_row.add_theme_constant_override("separation", 10)
	g_box.add_child(g_row)
	var g_info := VBoxContainer.new()
	g_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	g_info.add_theme_constant_override("separation", 2)
	g_row.add_child(g_info)
	var g_hdr := UiTheme.label("AKUN GOOGLE · SIMPAN PROGRES", 10, GOLD, 2)
	g_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	g_info.add_child(g_hdr)
	_google_lbl = UiTheme.label("Mode Tamu · Tautkan Google agar progres & VP aman", 11, Color(0.76, 0.90, 1.0), 2)
	_google_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_google_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_google_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g_info.add_child(_google_lbl)
	_google_btn = GoogleSignInBtn.new()
	_google_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_google_btn.pressed.connect(_on_google_btn_pressed)
	g_row.add_child(_google_btn)

	var done_btn := CyberActionBtn.new("SELESAI & KEMBALI", GOLD, "check", Vector2(0, 44), 16, true, "chevron_r")
	done_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	done_btn.pressed.connect(func():
		_on_save_name()
		back_requested.emit()
	)
	left_outer.add_child(done_btn)

	# ---------------- KOLOM KANAN: 5 Tab Heksagonal + Galeri Info + Bingkai Neon + Grid 5×2 ----------------
	var right := HudFrame.new(14, 10)
	right.size_flags_stretch_ratio = 1.18
	body.add_child(right)

	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)

	# Switcher Utama Kolom Kanan: FOTO AVATAR vs KARAKTER PION 3D (.GLB)
	var sec_row := HBoxContainer.new()
	sec_row.add_theme_constant_override("separation", 8)
	rv.add_child(sec_row)
	for s_spec in [["avatar", "AVATAR", NEON], ["pawn", "PION 3D", GOLD], ["dice", "DADU", VIOLET], ["flag", "BENDERA", COPPER]]:
		var sid: String = String(s_spec[0])
		var sb := HexTabBtn.new(String(s_spec[1]), s_spec[2] as Color)
		sb.custom_minimum_size = Vector2(0, 50)
		sb.pressed.connect(func(): _set_right_section(sid))
		sec_row.add_child(sb)
		_sec_btns[sid] = sb

	# --- BAGIAN A: GALERI FOTO AVATAR ---
	_avatar_section_box = VBoxContainer.new()
	_avatar_section_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_avatar_section_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_avatar_section_box.add_theme_constant_override("separation", 8)
	rv.add_child(_avatar_section_box)

	# 5 Tab Kategori Heksagonal
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	_avatar_section_box.add_child(tab_row)
	for ti in range(AvatarCatalog.TABS.size()):
		var tinfo: Dictionary = AvatarCatalog.TABS[ti]
		var tb := HexTabBtn.new(String(tinfo["label"]), tinfo["col"])
		var idx_cap: int = ti
		tb.pressed.connect(func():
			if _active_tab == idx_cap:
				return
			_active_tab = idx_cap
			_rebuild_avatar_grid()
			_refresh_tab_btns()
		)
		tab_row.add_child(tb)
		_tab_btns[ti] = tb

	# Baris Info Galeri Avatar
	var gal_hdr := HBoxContainer.new()
	gal_hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	gal_hdr.add_theme_constant_override("separation", 7)
	_avatar_section_box.add_child(gal_hdr)
	gal_hdr.add_child(VectorIcon.new("crown", GOLD, Vector2(18, 16)))
	_gallery_hdr_lbl = UiTheme.label("GALERI AVATAR (26 / 50)", 13, GOLD, 3)
	LobbyKit.slant(_gallery_hdr_lbl)
	gal_hdr.add_child(_gallery_hdr_lbl)

	_tab_meta_lbl = UiTheme.label("", 11, Color(0.70, 0.88, 1.0), 2)
	_tab_meta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tab_meta_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	gal_hdr.add_child(_tab_meta_lbl)

	_filter_opt = OptionButton.new()
	_filter_opt.focus_mode = Control.FOCUS_NONE
	_filter_opt.custom_minimum_size = Vector2(152, 44)
	_filter_opt.add_item("SEMUA", 0)
	_filter_opt.add_item("TERBUKA", 1)
	_filter_opt.add_item("TERKUNCI", 2)
	_filter_opt.add_theme_font_size_override("font_size", 13)
	_filter_opt.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	for fst in ["normal", "hover", "pressed", "focus"]:
		_filter_opt.add_theme_stylebox_override(fst, _input_box_style(NEON if fst != "hover" else GOLD, 2))
	_filter_opt.item_selected.connect(func(i: int):
		_filter_mode = i
		_rebuild_avatar_grid()
	)
	gal_hdr.add_child(_filter_opt)

	# Baris Pilih Bingkai Neon (6 Warna)
	var frame_hdr := HBoxContainer.new()
	frame_hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	frame_hdr.add_theme_constant_override("separation", 5)
	_avatar_section_box.add_child(frame_hdr)
	var f_lbl := UiTheme.label("BINGKAI:", 11, Color(0.76, 0.88, 1.0), 2)
	LobbyKit.slant(f_lbl)
	frame_hdr.add_child(f_lbl)
	for f in AvatarCatalog.FRAMES:
		var fid: String = String(f["id"])
		var fcol: Color = f["col"]
		var short_name: String = String(f["name"]).split(" ")[0].to_upper()
		var fb := FrameChipBtn.new(short_name, fcol)
		fb.pressed.connect(func():
			_sel_frame = fid
			PlayerProfile.set_frame_id(fid)
			_refresh_avatar_preview()
			_refresh_frame_btns()
			profile_updated.emit()
			_sync_profile_online()
		)
		frame_hdr.add_child(fb)
		_frame_btns[fid] = fb

	# Grid Avatar dibungkus ScrollContainer agar mudah digeser jari saat tab memiliki banyak avatar
	var av_sc := ScrollContainer.new()
	av_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	av_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	av_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	av_sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	av_sc.follow_focus = false
	av_sc.scroll_deadzone = 6
	_avatar_section_box.add_child(av_sc)

	_avatar_grid = GridContainer.new()
	_avatar_grid.columns = 5
	_avatar_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_avatar_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_avatar_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_avatar_grid.add_theme_constant_override("h_separation", 8)
	_avatar_grid.add_theme_constant_override("v_separation", 8)
	av_sc.add_child(_avatar_grid)

	# --- BAGIAN C: KOLEKSI SKIN DADU 3D (GRID 4 KOLOM: MERAH, KUNING, BIRU, HIJAU) ---
	_dice_section_box = VBoxContainer.new()
	_dice_section_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dice_section_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dice_section_box.add_theme_constant_override("separation", 6)
	_dice_section_box.visible = false
	rv.add_child(_dice_section_box)

	_dice_status_lbl = UiTheme.label("Pilih skin Dadu 3D default — disusun 4 kolom sesuai warna base.", 12, Color(0.86, 0.94, 1.0), 2)
	_dice_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_dice_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dice_section_box.add_child(_dice_status_lbl)

	var dice_base_hdr := HBoxContainer.new()
	dice_base_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dice_base_hdr.add_theme_constant_override("separation", 8)
	_dice_section_box.add_child(dice_base_hdr)
	var base_cols_meta: Array = [
		["MERAH", Color(0.92, 0.18, 0.22)],
		["KUNING", Color(0.96, 0.74, 0.10)],
		["BIRU", Color(0.14, 0.52, 0.96)],
		["HIJAU", Color(0.14, 0.74, 0.34)],
	]
	for bcm in base_cols_meta:
		var b_arr: Array = bcm as Array
		var b_name: String = String(b_arr[0])
		var b_col: Color = b_arr[1] as Color
		var col_pill := PanelContainer.new()
		col_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col_pill.custom_minimum_size = Vector2(0, 26)
		col_pill.add_theme_stylebox_override("panel", ToonStyle.with_margins(
			ToonStyle.sbox(b_col.darkened(0.18), 10, b_col.lightened(0.32), 2, 3), 6.0, 2.0, 6.0, 4.0))
		var col_lbl := UiTheme.label(b_name, 11, Color(1, 1, 1), 2)
		col_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		col_pill.add_child(col_lbl)
		dice_base_hdr.add_child(col_pill)

	var dice_scroll := ScrollContainer.new()
	dice_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dice_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dice_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dice_scroll.scroll_deadzone = 6
	dice_scroll.follow_focus = false
	dice_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_dice_section_box.add_child(dice_scroll)

	_dice_grid = GridContainer.new()
	_dice_grid.columns = 4
	_dice_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dice_grid.add_theme_constant_override("h_separation", 8)
	_dice_grid.add_theme_constant_override("v_separation", 8)
	_dice_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	dice_scroll.add_child(_dice_grid)

	# --- BAGIAN D: KOLEKSI BENDERA & EMBLEM BENTENG (GRID KARTU BESAR 3 KOLOM) ---
	_flag_section_box = VBoxContainer.new()
	_flag_section_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flag_section_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_flag_section_box.add_theme_constant_override("separation", 8)
	_flag_section_box.visible = false
	rv.add_child(_flag_section_box)

	_flag_status_lbl = UiTheme.label("Pilih Bendera & Emblem lantai benteng default untuk setiap pertandingan.", 12, Color(1.0, 0.84, 0.64), 2)
	_flag_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_flag_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_flag_section_box.add_child(_flag_status_lbl)

	var flag_scroll := ScrollContainer.new()
	flag_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flag_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	flag_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	flag_scroll.scroll_deadzone = 6
	flag_scroll.follow_focus = false
	flag_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	_flag_section_box.add_child(flag_scroll)

	_flag_grid = GridContainer.new()
	_flag_grid.columns = 3
	_flag_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flag_grid.add_theme_constant_override("h_separation", 10)
	_flag_grid.add_theme_constant_override("v_separation", 10)
	_flag_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	flag_scroll.add_child(_flag_grid)

	# --- BAGIAN B: PILIH KARAKTER PION 3D (.GLB) + LIVE PREVIEW 3D ---
	_pawn_section_box = VBoxContainer.new()
	_pawn_section_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pawn_section_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pawn_section_box.add_theme_constant_override("separation", 10)
	_pawn_section_box.visible = false
	rv.add_child(_pawn_section_box)

	# Strip info pion aktif ringkas (preview 3D GLB sudah dipindah ke panggung hero kiri)
	var p_top := PanelContainer.new()
	p_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_top.custom_minimum_size = Vector2(0, 68)
	p_top.add_theme_stylebox_override("panel", _input_box_style(GOLD, 2))
	_pawn_section_box.add_child(p_top)

	var p_info_v := VBoxContainer.new()
	p_info_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_info_v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p_info_v.add_theme_constant_override("separation", 3)
	p_top.add_child(p_info_v)

	var p_hdr_row := HBoxContainer.new()
	p_hdr_row.add_theme_constant_override("separation", 8)
	p_info_v.add_child(p_hdr_row)

	_pawn_name_lbl = UiTheme.label("BUDDY KLASIK", 20, GOLD, 4)
	_pawn_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_pawn_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_hdr_row.add_child(_pawn_name_lbl)

	_pawn_rar_pill = StatusBadgePill.new("star", "COMMON", NEON)
	p_hdr_row.add_child(_pawn_rar_pill)

	_pawn_desc_lbl = UiTheme.label("Pion 3D klasik bawaan dengan gaya ikonik 3D Ludo.", 12, Color(0.84, 0.94, 1.0), 2)
	_pawn_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_pawn_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p_info_v.add_child(_pawn_desc_lbl)

	_pawn_state_lbl = UiTheme.label("✓ Aktif digunakan pada pertandingan 3D Ludo", 12, EMERALD, 2)
	_pawn_state_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_pawn_state_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p_info_v.add_child(_pawn_state_lbl)

	var p_gal_hdr := HBoxContainer.new()
	p_gal_hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	p_gal_hdr.add_theme_constant_override("separation", 8)
	_pawn_section_box.add_child(p_gal_hdr)
	p_gal_hdr.add_child(VectorIcon.new("crown", GOLD, Vector2(18, 16)))
	_pawn_hdr_lbl = UiTheme.label("KOLEKSI KARAKTER PION", 13, GOLD, 3)
	_pawn_hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	LobbyKit.slant(_pawn_hdr_lbl)
	p_gal_hdr.add_child(_pawn_hdr_lbl)

	var p_sc := ScrollContainer.new()
	p_sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p_sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	p_sc.follow_focus = false
	p_sc.scroll_deadzone = 6
	var vsb: VScrollBar = p_sc.get_v_scroll_bar()
	if vsb != null:
		vsb.custom_minimum_size = Vector2(20, 0)
		var g_sb := StyleBoxFlat.new()
		g_sb.bg_color = Color(0.20, 0.85, 1.0, 0.78)
		g_sb.set_corner_radius_all(8)
		var g_hi := StyleBoxFlat.new()
		g_hi.bg_color = Color(1.0, 0.84, 0.24, 0.95)
		g_hi.set_corner_radius_all(8)
		var tr_sb := StyleBoxFlat.new()
		tr_sb.bg_color = Color(0.04, 0.09, 0.20, 0.85)
		tr_sb.set_corner_radius_all(8)
		vsb.add_theme_stylebox_override("grabber", g_sb)
		vsb.add_theme_stylebox_override("grabber_highlight", g_hi)
		vsb.add_theme_stylebox_override("grabber_pressed", g_hi)
		vsb.add_theme_stylebox_override("scroll", tr_sb)

	var sc_up := Button.new()
	sc_up.text = "▲ ATAS"
	sc_up.focus_mode = Control.FOCUS_NONE
	sc_up.custom_minimum_size = Vector2(96, 40)
	sc_up.add_theme_font_size_override("font_size", 13)
	LobbyKit.style_segment(sc_up, true, NEON)
	sc_up.pressed.connect(func():
		p_sc.scroll_vertical = maxi(0, p_sc.scroll_vertical - 280)
	)
	p_gal_hdr.add_child(sc_up)

	var sc_dn := Button.new()
	sc_dn.text = "▼ BAWAH"
	sc_dn.focus_mode = Control.FOCUS_NONE
	sc_dn.custom_minimum_size = Vector2(104, 40)
	sc_dn.add_theme_font_size_override("font_size", 13)
	LobbyKit.style_segment(sc_dn, true, GOLD)
	sc_dn.pressed.connect(func():
		p_sc.scroll_vertical = p_sc.scroll_vertical + 280
	)
	p_gal_hdr.add_child(sc_dn)

	_pawn_section_box.add_child(p_sc)

	var p_pad := MarginContainer.new()
	p_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_pad.mouse_filter = Control.MOUSE_FILTER_PASS
	p_pad.add_theme_constant_override("margin_right", 10)
	p_pad.add_theme_constant_override("margin_bottom", 12)
	p_sc.add_child(p_pad)

	_pawn_grid = GridContainer.new()
	_pawn_grid.columns = 3
	_pawn_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pawn_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_pawn_grid.add_theme_constant_override("h_separation", 10)
	_pawn_grid.add_theme_constant_override("v_separation", 10)
	p_pad.add_child(_pawn_grid)

	_rebuild_avatar_grid()
	_pawn_grid_dirty = true
	_set_right_section("avatar")


# =========================================================================
# PEMBARUAN GRID & WIDGET
# =========================================================================
func _rebuild_avatar_grid() -> void:
	if _avatar_grid == null:
		return
	for ch in _avatar_grid.get_children():
		ch.queue_free()
	_avatar_tiles.clear()

	var items: Array = AvatarCatalog.get_tab_avatars(_active_tab)
	var unlocked_in_tab: int = 0
	var locked_in_tab: int = 0
	var shown: int = 0

	for av in items:
		var aid: String = String(av["id"])
		var aname: String = String(av["name"])
		var rar: String = String(av["rarity"])
		var rcol: Color = AvatarCatalog.rarity_color(rar)
		var is_unlocked: bool = PlayerProfile.is_avatar_unlocked(aid)
		var gtag: String = AvatarCatalog.gift_tag(aid)
		if is_unlocked:
			unlocked_in_tab += 1
		else:
			locked_in_tab += 1
		if (_filter_mode == 1 and not is_unlocked) or (_filter_mode == 2 and is_unlocked):
			continue
		shown += 1

		var tile := AvatarCardTile.new(aid, aname, rar, rcol, is_unlocked, gtag)
		if is_unlocked:
			tile.tapped.connect(func():
				_sel_avatar = aid
				PlayerProfile.set_avatar_id(aid)
				_refresh_avatar_preview()
				_refresh_avatar_tiles()
				profile_updated.emit()
				_sync_profile_online()
			)
		else:
			var cap_aid: String = aid
			var cap_aname: String = aname
			var cap_gtag: String = gtag
			tile.tapped.connect(func():
				var li: Dictionary = AvatarCatalog.get_lock_info(cap_aid)
				if bool(li.get("can_buy", false)):
					var rc: Node = get_node_or_null("/root/RankingClient")
					if rc != null and rc.has_method("purchase_item"):
						rc.call("purchase_item", String(li.get("buy_id", "dlc_avatar_" + cap_aid)))
						if _save_status != null:
							_save_status.text = "Membeli avatar %s..." % cap_aname
							_save_status.add_theme_color_override("font_color", GOLD)
						return
				if _save_status != null:
					var h_txt: String = String(li.get("hint", "")).strip_edges()
					_save_status.text = h_txt if h_txt != "" else ("%s terkunci (%s) — buka melalui Rank atau Shop!" % [cap_aname, cap_gtag])
					_save_status.add_theme_color_override("font_color", GOLD)
			)
		_avatar_grid.add_child(tile)
		_avatar_tiles[aid] = tile

	if shown == 0:
		var empty_l := UiTheme.label("Tidak ada avatar di filter ini", 13, Color(0.70, 0.84, 0.98), 2)
		_avatar_grid.add_child(empty_l)

	if _tab_meta_lbl != null:
		var tlabel: String = String(AvatarCatalog.TABS[clampi(_active_tab, 0, AvatarCatalog.TABS.size() - 1)]["label"])
		if locked_in_tab > 0:
			_tab_meta_lbl.text = "%s · %d Terbuka · %d Gift" % [tlabel, unlocked_in_tab, locked_in_tab]
		else:
			_tab_meta_lbl.text = "%s · %d Terbuka Gratis" % [tlabel, unlocked_in_tab]

	_refresh_avatar_tiles()


func _refresh_avatar_tiles() -> void:
	for aid in _avatar_tiles.keys():
		var tile: AvatarCardTile = _avatar_tiles[aid]
		if tile != null:
			tile.set_selected(String(aid) == _sel_avatar)


func _refresh_frame_btns() -> void:
	for fid in _frame_btns.keys():
		var b: FrameChipBtn = _frame_btns[fid]
		if b != null:
			b.set_active(String(fid) == _sel_frame)


func _refresh_tab_btns() -> void:
	for ti in _tab_btns.keys():
		var b: HexTabBtn = _tab_btns[ti]
		if b != null:
			b.set_active(int(ti) == _active_tab)


func _refresh_avatar_preview() -> void:
	var fcol: Color = AvatarCatalog.frame_color(_sel_frame)
	if _avatar_preview != null:
		_avatar_preview.set_avatar(AvatarCatalog.load_avatar(_sel_avatar), fcol)
	if _hero != null:
		_hero.set_avatar(AvatarCatalog.load_avatar(_sel_avatar), fcol)
	var av_info: Dictionary = AvatarCatalog.get_info(_sel_avatar)
	if _avatar_title_lbl != null:
		_avatar_title_lbl.tooltip_text = String(av_info["name"])
	var rar: String = String(av_info["rarity"])
	var rcol: Color = AvatarCatalog.rarity_color(rar)
	if _avatar_rarity_pill != null:
		_avatar_rarity_pill.set_badge(rar, rcol)
	var unlocked_cnt: int = PlayerProfile.unlocked_avatar_count()
	var total_cnt: int = AvatarCatalog.AVATARS.size()
	if _unlock_pill != null:
		_unlock_pill.set_badge("%d/%d TERBUKA" % [unlocked_cnt, total_cnt], EMERALD)
	if _gallery_hdr_lbl != null:
		_gallery_hdr_lbl.text = "GALERI AVATAR (%d / %d)" % [unlocked_cnt, total_cnt]


func _on_reroll_profile() -> void:
	randomize()
	var loc_name: String = PlayerProfile.roll_local_nickname()
	var loc_av: String = PlayerProfile.roll_random_avatar_id()
	var loc_fr: String = PlayerProfile.roll_random_frame_id()
	PlayerProfile.apply_bootstrapped_profile(loc_name, loc_av, loc_fr, false)
	PlayerProfile.set_pawn_id(PlayerProfile.roll_random_pawn_id())
	PlayerProfile.set_dice_id(PlayerProfile.roll_random_dice_id())
	PlayerProfile.set_flag_id(PlayerProfile.roll_random_flag_id())
	_sel_avatar = PlayerProfile.avatar_id()
	_sel_frame = PlayerProfile.frame_id()
	_sel_pawn = PlayerProfile.pawn_id()
	_sel_dice = PlayerProfile.dice_id()
	_sel_flag = PlayerProfile.flag_id()
	_active_tab = AvatarCatalog.find_tab_index(_sel_avatar)
	var pn: String = PlayerProfile.player_name()
	if _name_input != null:
		_name_input.text = pn
	if _name_display != null:
		_name_display.text = pn
	_refresh_avatar_preview()
	_refresh_frame_btns()
	_refresh_tab_btns()
	_rebuild_avatar_grid()
	_refresh_pawn_tiles()
	_refresh_pawn_preview(true)
	_rebuild_dice_cards()
	_rebuild_flag_cards()
	profile_updated.emit()

	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc != null and rc.has_method("bootstrap_profile"):
		if _save_status != null:
			_save_status.text = "Mengacak gamertag unik dari server..."
			_save_status.add_theme_color_override("font_color", NEON)
		rc.bootstrap_profile(true)
	elif _save_status != null:
		_save_status.text = "Profil acak lokal siap: %s" % pn
		_save_status.add_theme_color_override("font_color", GOLD)


func _on_server_profile_bootstrapped(ok: bool, _pl: Dictionary) -> void:
	_sel_avatar = PlayerProfile.avatar_id()
	_sel_frame = PlayerProfile.frame_id()
	_active_tab = AvatarCatalog.find_tab_index(_sel_avatar)
	var pn: String = PlayerProfile.player_name()
	if _name_input != null:
		_name_input.text = pn
	if _name_display != null:
		_name_display.text = pn
	_refresh_avatar_preview()
	_refresh_frame_btns()
	_refresh_tab_btns()
	_rebuild_avatar_grid()
	profile_updated.emit()
	if _save_status != null:
		if ok:
			_save_status.text = "Profil acak unik: %s" % pn
			_save_status.add_theme_color_override("font_color", EMERALD)
		else:
			_save_status.text = "Profil acak lokal siap (offline)"
			_save_status.add_theme_color_override("font_color", GOLD)


func _on_save_name() -> void:
	if _name_input == null:
		return
	var raw: String = _name_input.text.strip_edges()
	PlayerProfile.set_player_name(raw)
	var saved: String = PlayerProfile.player_name()
	_name_input.text = saved
	if _name_display != null:
		_name_display.text = saved
	if _save_status != null:
		_save_status.text = "Disimpan: %s" % saved
		_save_status.add_theme_color_override("font_color", EMERALD)
	profile_updated.emit()
	_sync_profile_online()


func _refresh_colors() -> void:
	for i in _swatches.keys():
		var tile: TeamColorTile = _swatches[i]
		if tile != null:
			tile.set_active(int(i) == _color_idx)


func _set_right_section(sec: String) -> void:
	_right_section = sec if sec in ["avatar", "pawn", "dice", "flag"] else "avatar"
	if _avatar_section_box != null:
		_avatar_section_box.visible = (_right_section == "avatar")
	if _pawn_section_box != null:
		_pawn_section_box.visible = (_right_section == "pawn")
	if _dice_section_box != null:
		_dice_section_box.visible = (_right_section == "dice")
	if _flag_section_box != null:
		_flag_section_box.visible = (_right_section == "flag")
	for k in _sec_btns.keys():
		var b: HexTabBtn = _sec_btns[k]
		if b != null:
			b.set_active(String(k) == _right_section)
	if _right_section == "pawn":
		if _pawn_grid_dirty:
			_rebuild_pawn_grid()
		_refresh_pawn_preview(false)
	elif _right_section == "dice":
		_rebuild_dice_cards()
	elif _right_section == "flag":
		_rebuild_flag_cards()

func _style_cosmetic_card(card: PanelContainer, active: bool, _accent: Color, unlocked: bool) -> void:
	card.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.card_box(18, active, not unlocked), 8.0, 8.0, 8.0, 10.0))

func _make_cosmetic_card(title_txt: String, tex: Texture2D, img_sz: Vector2, active: bool, unlocked: bool, is_dlc: bool, badge_txt: String, accent: Color, on_tap: Callable) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 158)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	_style_cosmetic_card(card, active, accent, unlocked)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vb)

	var pic_wrap := CenterContainer.new()
	pic_wrap.custom_minimum_size = Vector2(0, img_sz.y + 8)
	pic_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(pic_wrap)

	var thumb_frame := PanelContainer.new()
	thumb_frame.custom_minimum_size = img_sz
	thumb_frame.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	thumb_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tf_sb := StyleBoxFlat.new()
	tf_sb.bg_color = Color(0.04, 0.08, 0.18, 0.92)
	tf_sb.set_corner_radius_all(14)
	tf_sb.border_color = GOLD if active else (Color(accent.r, accent.g, accent.b, 0.85) if unlocked else Color(0.32, 0.40, 0.56, 0.50))
	tf_sb.set_border_width_all(3 if active else 2)
	thumb_frame.add_theme_stylebox_override("panel", tf_sb)
	pic_wrap.add_child(thumb_frame)

	var tr := TextureRect.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.texture = tex
	tr.modulate = Color(1, 1, 1, 1.0 if unlocked else 0.45)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	thumb_frame.add_child(tr)

	var tl := UiTheme.label(title_txt.to_upper(), 12, Color(1, 1, 1) if active else Color(0.88, 0.94, 1.0), 2)
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.clip_text = true
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(tl)

	var tag_txt: String = "AKTIF" if active else (badge_txt if not unlocked else ("EKSTRA" if is_dlc else "GRATIS"))
	var tag_bg: Color = accent.darkened(0.25) if active else (Color(0.26, 0.12, 0.14, 0.90) if not unlocked else Color(0.06, 0.14, 0.28, 0.90))
	var tag_fg: Color = Color(1, 1, 1) if active else (Color(1.0, 0.72, 0.56) if not unlocked else (GOLD if is_dlc else Color(0.68, 0.88, 1.0)))
	var pill := UiTheme.pill(tag_txt, tag_bg, tag_fg)
	pill.add_theme_font_size_override("font_size", 10)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(pill)

	# Touch tap with drag guard so scrolling never triggers accidental selection
	var drag_state := {"down": false, "pos": Vector2.ZERO}
	card.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var mb := ev as InputEventMouseButton
			if mb.pressed:
				drag_state["down"] = true
				drag_state["pos"] = mb.global_position
			elif bool(drag_state["down"]):
				drag_state["down"] = false
				if mb.global_position.distance_to(drag_state["pos"] as Vector2) < 14.0:
					on_tap.call()
	)
	return card

func _rebuild_dice_cards() -> void:
	_sel_dice = PlayerProfile.dice_id()
	if _dice_grid == null:
		return
	for ch in _dice_grid.get_children():
		ch.queue_free()
	_dice_cards.clear()
	var base_accents: Array = [
		Color(0.95, 0.26, 0.30), # Kolom 1: MERAH
		Color(1.00, 0.80, 0.20), # Kolom 2: KUNING
		Color(0.24, 0.68, 1.00), # Kolom 3: BIRU
		Color(0.22, 0.84, 0.44), # Kolom 4: HIJAU
	]
	var d_idx: int = 0
	for did_v in LudoCatalog.list_dice_ids():
		var did: String = String(did_v)
		var li: Dictionary = LudoCatalog.get_dice_lock_info(did)
		var unlocked: bool = bool(li.get("unlocked", true))
		var badge: String = String(li.get("badge", "TERKUNCI"))
		var dtex: Texture2D = LudoCatalog.get_dice_thumb_texture(did)
		var cap_id: String = did
		var cap_li: Dictionary = li
		var col_acc: Color = base_accents[d_idx % 4] as Color
		var card := _make_cosmetic_card(
			LudoCatalog.get_dice_title(did),
			dtex,
			Vector2(72, 72),
			did == _sel_dice,
			unlocked,
			LudoCatalog.is_dlc_dice(did),
			badge,
			col_acc,
			func(): _on_pick_dice(cap_id, cap_li)
		)
		card.custom_minimum_size = Vector2(0, 140)
		_dice_grid.add_child(card)
		_dice_cards[did] = card
		d_idx += 1

func _rebuild_flag_cards() -> void:
	_sel_flag = PlayerProfile.flag_id()
	if _flag_grid == null:
		return
	for ch in _flag_grid.get_children():
		ch.queue_free()
	_flag_cards.clear()
	var tc: Color = TeamColors.color_at(_color_idx)
	for fid_v in LudoCatalog.list_flag_ids():
		var fid: String = String(fid_v)
		var li: Dictionary = LudoCatalog.get_flag_lock_info(fid)
		var unlocked: bool = bool(li.get("unlocked", true))
		var badge: String = String(li.get("badge", "TERKUNCI"))
		var fdef: Dictionary = LudoCatalog.load_flag_def(fid)
		var ftex: Texture2D = LudoBoardBuilder._generate_flag_texture(fdef, tc)
		var cap_fid: String = fid
		var cap_fli: Dictionary = li
		var card := _make_cosmetic_card(
			LudoCatalog.get_flag_title(fid),
			ftex,
			Vector2(114, 72),
			fid == _sel_flag,
			unlocked,
			LudoCatalog.is_dlc_flag(fid),
			badge,
			COPPER,
			func(): _on_pick_flag(cap_fid, cap_fli)
		)
		_flag_grid.add_child(card)
		_flag_cards[fid] = card

func _on_pick_dice(did: String, li: Dictionary) -> void:
	if not bool(li.get("unlocked", true)):
		if bool(li.get("can_buy", false)):
			var rc: Node = get_node_or_null("/root/RankingClient")
			if rc != null and rc.has_method("purchase_item"):
				rc.call("purchase_item", String(li.get("buy_id", "dlc_" + did)))
				if _dice_status_lbl != null:
					_dice_status_lbl.text = "Membeli skin dadu %s..." % LudoCatalog.get_dice_title(did)
				return
		if _dice_status_lbl != null:
			_dice_status_lbl.text = String(li.get("hint", "Dadu masih terkunci."))
		return
	_sel_dice = did
	PlayerProfile.set_dice_id(did)
	if LudoCatalog.is_dlc_dice(did):
		var dlc_d: Node = get_node_or_null("/root/DlcManager")
		if dlc_d != null and dlc_d.has_method("get_installed_path") and dlc_d.has_method("download_package"):
			var inst_p: String = String(dlc_d.call("get_installed_path", did))
			if inst_p == "" or not FileAccess.file_exists(inst_p):
				dlc_d.call("download_package", did)
	_rebuild_dice_cards()
	if _dice_status_lbl != null:
		_dice_status_lbl.text = "Dadu default aktif: %s" % LudoCatalog.get_dice_title(did)
	profile_updated.emit()

func _on_pick_flag(fid: String, li: Dictionary) -> void:
	if not bool(li.get("unlocked", true)):
		if bool(li.get("can_buy", false)):
			var rc: Node = get_node_or_null("/root/RankingClient")
			if rc != null and rc.has_method("purchase_item"):
				rc.call("purchase_item", String(li.get("buy_id", "dlc_" + fid)))
				if _flag_status_lbl != null:
					_flag_status_lbl.text = "Membeli bendera %s..." % LudoCatalog.get_flag_title(fid)
				return
		if _flag_status_lbl != null:
			_flag_status_lbl.text = String(li.get("hint", "Bendera masih terkunci."))
		return
	_sel_flag = fid
	PlayerProfile.set_flag_id(fid)
	_rebuild_flag_cards()
	if _flag_status_lbl != null:
		_flag_status_lbl.text = "Bendera & Emblem default aktif: %s" % LudoCatalog.get_flag_title(fid)
	profile_updated.emit()

func _rebuild_pawn_grid() -> void:
	if _pawn_grid == null:
		return
	_pawn_grid_dirty = false
	for ch in _pawn_grid.get_children():
		ch.queue_free()
	_pawn_tiles.clear()

	var all_p: Array = PawnCatalog.all_pawns()
	if _pawn_hdr_lbl != null:
		_pawn_hdr_lbl.text = "KOLEKSI KARAKTER PION 3D (%d MODEL)" % all_p.size()

	for p_item in all_p:
		var info: Dictionary = p_item as Dictionary
		var pid: String = String(info.get("id", ""))
		var tile := PawnCardTile.new(info)
		var cap_pid: String = pid
		tile.tapped.connect(func(): _on_pawn_tapped(cap_pid))
		_pawn_grid.add_child(tile)
		_pawn_tiles[pid] = tile

	_refresh_pawn_tiles()


func _refresh_pawn_tiles() -> void:
	for pid in _pawn_tiles.keys():
		var tile: PawnCardTile = _pawn_tiles[pid]
		if tile != null:
			tile.set_selected(String(pid) == _sel_pawn)


func _on_pawn_tapped(pid: String) -> void:
	var info: Dictionary = PawnCatalog.find_pawn(pid)
	var clean_id: String = String(info.get("id", PawnCatalog.DEFAULT_PAWN_ID))
	var pname: String = String(info.get("name", clean_id))
	if bool(info.get("locked", false)):
		if bool(info.get("can_buy", false)):
			var rc: Node = get_node_or_null("/root/RankingClient")
			if rc != null and rc.has_method("purchase_item"):
				var is_core: bool = String(info.get("source", "core")) != "dlc"
				var buy_key: String = "dlc_pawn_" + clean_id if is_core else "dlc_" + clean_id
				rc.call("purchase_item", buy_key)
				if _save_status != null:
					_save_status.text = "Membeli karakter pion %s..." % pname
					_save_status.add_theme_color_override("font_color", GOLD)
				return
		if _save_status != null:
			var hint_p: String = String(info.get("unlock_hint", "")).strip_edges()
			_save_status.text = hint_p if hint_p != "" else ("Karakter pion '%s' masih terkunci." % pname)
			_save_status.add_theme_color_override("font_color", GOLD)
		return
	_sel_pawn = clean_id
	if bool(info.get("installed", false)):
		PlayerProfile.set_pawn_id(clean_id)
		if _save_status != null:
			_save_status.text = "Karakter Pion 3D aktif: %s" % pname
			_save_status.add_theme_color_override("font_color", EMERALD)
		profile_updated.emit()
	else:
		var dlc: Node = get_node_or_null("/root/DlcManager")
		if dlc != null and dlc.has_method("download_package"):
			dlc.download_package(clean_id)
		if _save_status != null:
			_save_status.text = "Mengunduh karakter pion 3D '%s'..." % pname
			_save_status.add_theme_color_override("font_color", GOLD)
	_refresh_pawn_tiles()
	_refresh_pawn_preview(true)


func _refresh_pawn_preview(force: bool = false) -> void:
	var info: Dictionary = PawnCatalog.find_pawn(_sel_pawn)
	var pname: String = String(info.get("name", "Buddy Klasik"))
	var rar: String = String(info.get("rarity", "COMMON")).to_upper()
	var rcol: Color = AvatarCatalog.rarity_color(rar)
	var is_inst: bool = bool(info.get("installed", false))
	# Penanda sumber: DLC diberi tanda *, karakter core (bawaan) polos
	var is_dlc: bool = String(info.get("source", "core")) == "dlc"
	var star: String = " *" if is_dlc else ""

	if _pawn_badge_pill != null:
		_pawn_badge_pill.set_badge(pname.to_upper() + star, GOLD)
	if _pawn_name_lbl != null:
		_pawn_name_lbl.text = pname.to_upper() + star
	if _pawn_desc_lbl != null:
		_pawn_desc_lbl.text = String(info.get("desc", "Karakter pion 3D Ludo."))
	if _pawn_rar_pill != null:
		_pawn_rar_pill.set_badge(rar, rcol)
	if _pawn_state_lbl != null:
		if is_inst:
			_pawn_state_lbl.text = "✓ Aktif digunakan pada pertandingan 3D Ludo" + ("  ·  * = karakter ekstra" if is_dlc else "  ·  karakter core")
			_pawn_state_lbl.add_theme_color_override("font_color", EMERALD)
		else:
			_pawn_state_lbl.text = "⬇ Ketuk kartu untuk mengunduh model 3D DLC"
			_pawn_state_lbl.add_theme_color_override("font_color", GOLD)

	if _pawn_preview_pivot == null:
		return
	var pc: int = clampi(_color_idx, 0, TeamColors.NAMES.size() - 1)
	var key: String = "%s|%d" % [_sel_pawn, pc]
	if not force and key == _pawn_preview_key:
		return
	_pawn_preview_key = key

	for ch in _pawn_preview_pivot.get_children():
		ch.queue_free()

	var pal: Dictionary = TeamColors.palette(pc)
	var tcol: Color = pal["main"] as Color
	if _pawn_pedestal_mat != null:
		_pawn_pedestal_mat.emission = tcol

	var res: Dictionary = PawnCatalog.instantiate_pawn(_sel_pawn, tcol)
	var node: Node3D = res.get("node", null) as Node3D
	if node != null:
		_pawn_preview_pivot.add_child(node)


func refresh(color_idx: int) -> void:
	_color_idx = color_idx
	_sel_avatar = PlayerProfile.avatar_id()
	_sel_frame = PlayerProfile.frame_id()
	_sel_pawn = PlayerProfile.pawn_id()
	_sel_dice = PlayerProfile.dice_id()
	_sel_flag = PlayerProfile.flag_id()
	_active_tab = AvatarCatalog.find_tab_index(_sel_avatar)
	if _name_display == null:
		return
	var pn: String = PlayerProfile.player_name()
	_name_display.text = pn
	if _name_input != null:
		_name_input.text = pn
	var vp_val: int = PlayerProfile.vp_total()
	var rp_val: int = PlayerProfile.rank_points()
	var vp_str: String = "%s VP" % PlayerWallet.fmt(vp_val)
	var rc_p: Node = get_node_or_null("/root/RankingClient")
	var season_id: String = String(rc_p.get("active_season")) if rc_p != null and "active_season" in rc_p else "S1"
	if _header_pill != null:
		_header_pill.set_data(season_id, vp_str)
	if _hdr_vp_lbl != null:
		_hdr_vp_lbl.text = vp_str
	if _hdr_pts_lbl != null:
		_hdr_pts_lbl.text = "%s PTS" % PlayerWallet.fmt(rp_val)
	var t_matches: int = int(rc_p.get("local_matches")) if rc_p != null and "local_matches" in rc_p else 0
	var t_wins: int = int(rc_p.get("local_wins")) if rc_p != null and "local_wins" in rc_p else 0
	var active_ttl: String = PlayerProfile.active_title_name(t_matches, t_wins, rp_val, vp_val)
	var unlocked_ttls: Array = PlayerProfile.unlocked_titles(t_matches, t_wins, rp_val, vp_val)
	if _avatar_title_lbl != null:
		_avatar_title_lbl.text = "LV.%d · %s" % [PlayerProfile.level(), active_ttl.to_upper()]
	if _title_btn != null:
		_title_btn.text = "GELAR: %s (%d/%d terbuka) · KETUK GANTI" % [active_ttl.to_upper(), unlocked_ttls.size(), PlayerProfile.TITLE_CATALOG.size()]
	if _coins_tile != null:
		_coins_tile.set_value(PlayerWallet.fmt(t_wins))
	if _gems_tile != null:
		_gems_tile.set_value(PlayerWallet.fmt(rp_val))
	if _wave_tile != null:
		_wave_tile.set_value("%d%%" % (int(round(100.0 * float(t_wins) / float(t_matches))) if t_matches > 0 else 0))
	if _trophy_tile != null:
		_trophy_tile.set_value(PlayerWallet.fmt(t_matches))
	if _stat_main != null:
		_stat_main.set_value(PlayerWallet.fmt(t_matches))
	if _stat_lose != null:
		_stat_lose.set_value(PlayerWallet.fmt(maxi(0, t_matches - t_wins)))
	if _xp_tile != null:
		_xp_tile.set_value(PlayerWallet.fmt(int(rc_p.get("local_xp")) if rc_p != null and "local_xp" in rc_p else 0))
	if _uid_lbl != null:
		var pid_s: String = String(rc_p.get("player_id")) if rc_p != null and "player_id" in rc_p else ""
		_uid_copy = pid_s
		_uid_lbl.text = "UID: %s" % (pid_s.right(12) if pid_s.length() > 12 else (pid_s if pid_s != "" else "-"))
	_refresh_status_pills()
	if _save_status != null:
		_save_status.text = "Avatar & nama otomatis tersimpan lokal"
		_save_status.add_theme_color_override("font_color", Color(0.62, 0.78, 0.94))
	_refresh_avatar_preview()
	_refresh_frame_btns()
	_refresh_tab_btns()
	_rebuild_avatar_grid()
	if _right_section == "pawn":
		_rebuild_pawn_grid()
	else:
		_pawn_grid_dirty = true
	_refresh_pawn_preview(true)
	_refresh_colors()
	_refresh_google_account()
	if _left_scroll != null:
		_left_scroll.scroll_vertical = 0
		call_deferred("_reset_left_scroll")


func _reset_left_scroll() -> void:
	if _left_scroll != null:
		_left_scroll.scroll_vertical = 0


func _on_cycle_profile_title() -> void:
	var rc_p: Node = get_node_or_null("/root/RankingClient")
	var t_matches: int = int(rc_p.get("local_matches")) if rc_p != null and "local_matches" in rc_p else 0
	var t_wins: int = int(rc_p.get("local_wins")) if rc_p != null and "local_wins" in rc_p else 0
	var rp_val: int = PlayerProfile.rank_points()
	var vp_val: int = PlayerProfile.vp_total()
	var unlocked: Array = PlayerProfile.unlocked_titles(t_matches, t_wins, rp_val, vp_val)
	if unlocked.size() <= 1:
		if _save_status != null:
			_save_status.text = "Main & menang untuk membuka %d gelar lainnya!" % (PlayerProfile.TITLE_CATALOG.size() - unlocked.size())
		return
	var cur: String = PlayerProfile.title_id()
	var cur_i: int = 0
	for i in range(unlocked.size()):
		if String((unlocked[i] as Dictionary)["id"]) == cur:
			cur_i = i
			break
	var next_t: Dictionary = unlocked[(cur_i + 1) % unlocked.size()] as Dictionary
	PlayerProfile.set_title_id(String(next_t["id"]))
	var nm: String = String(next_t["name"])
	if _avatar_title_lbl != null:
		_avatar_title_lbl.text = "LV.%d · %s" % [PlayerProfile.level(), nm.to_upper()]
	if _title_btn != null:
		_title_btn.text = "GELAR: %s (%d/%d terbuka) · KETUK GANTI" % [nm.to_upper(), unlocked.size(), PlayerProfile.TITLE_CATALOG.size()]
	if _save_status != null:
		_save_status.text = "✓ Gelar profil diubah ke: %s" % nm
		_save_status.add_theme_color_override("font_color", EMERALD)

func _refresh_status_pills() -> void:
	var ga0: Node = get_node_or_null("/root/GoogleAuth")
	var linked: bool = ga0 != null and ga0.has_method("is_linked") and bool(ga0.call("is_linked"))
	if _google_pill != null:
		if linked:
			_google_pill.set_badge("GOOGLE ✓", EMERALD)
		else:
			_google_pill.set_badge("TAMU", Color(0.70, 0.82, 0.96))
	if _online_pill != null:
		var rc0: Node = get_node_or_null("/root/RankingClient")
		var last_sync: int = int(rc0.get("last_server_sync_unix")) if rc0 != null and "last_server_sync_unix" in rc0 else 0
		var online: bool = last_sync > 0 and (int(Time.get_unix_time_from_system()) - last_sync) < 1800
		_online_pill.set_badge("ONLINE" if online else "OFFLINE", EMERALD if online else Color(0.62, 0.66, 0.76))


func _refresh_google_account() -> void:
	_refresh_status_pills()
	if _google_lbl == null or _google_btn == null:
		return
	var ga: Node = get_node_or_null("/root/GoogleAuth")
	if ga == null or not ga.has_method("plugin_available") or not bool(ga.call("plugin_available")):
		_google_lbl.text = "Mode Tamu · Login Google tersedia di aplikasi Play Store"
		_google_lbl.add_theme_color_override("font_color", Color(0.68, 0.80, 0.94))
		_google_btn.visible = false
		return
	var is_busy_now: bool = bool(ga.call("is_busy"))
	if bool(ga.call("is_linked")):
		_google_lbl.text = "✓ Tertaut: %s (Data aman lintas HP)" % String(ga.email_masked)
		_google_lbl.add_theme_color_override("font_color", EMERALD)
		_google_btn.visible = true
		_google_btn.set_linked_mode(true, is_busy_now)
	else:
		if ga.has_method("login_ready") and not bool(ga.call("login_ready")) and ga.has_method("retry_probe"):
			ga.call("retry_probe")
		if is_busy_now:
			_google_lbl.text = "Membuka akun Google dari HP..."
			_google_lbl.add_theme_color_override("font_color", GOLD)
		else:
			_google_lbl.text = "Mode Tamu · Tautkan Google agar VP & progres aman"
			_google_lbl.add_theme_color_override("font_color", Color(0.82, 0.94, 1.0))
		_google_btn.visible = true
		_google_btn.set_linked_mode(false, is_busy_now)


func _on_google_btn_pressed() -> void:
	var ga: Node = get_node_or_null("/root/GoogleAuth")
	if ga == null:
		return
	if bool(ga.call("is_linked")):
		ga.call("sign_out")
	else:
		if _google_lbl != null:
			_google_lbl.text = "Membuka login Google..."
			_google_lbl.add_theme_color_override("font_color", GOLD)
		ga.call("sign_in")
	_refresh_google_account()
