extends Control
# LudoMainLobby.gd — Lobi Utama 3D Ludo bergaya 1:1 The Cup Tip (Futuristik Esports Cyberpunk Neon).
# Header Kiri: Profile Chip (Avatar + Frame + Nama + Pill Warna + Lv/Rank + XP Bar) + CyberNavBtn (MISI, RANK, SHOP).
# Header Tengah: WingedLogoArt (sayap emas + mahkota) "3D LUDO" + HexBanner "PILIH MAP LUDO".
# Header Kanan: GearButton (Pengaturan/Akun) + RankButton (Leaderboard) + Pill VP & PTS.
# Tengah: Carousel Kartu Map Chamfered Neon (310x408) + CyberArrowBtn (kiri/kanan) + HexBulletButton (MAIN ▶).
# Bawah: Bottom Cyber Dock (///// · Dot Indikator · Tagline).

const UiTheme = preload("res://scripts/UiTheme.gd")
const LobbyKit = preload("res://scripts/LobbyKit.gd")
const TeamColors = preload("res://scripts/TeamColors.gd")
const PlayerProfile = preload("res://scripts/PlayerProfile.gd")
const PlayerWallet = preload("res://scripts/PlayerWallet.gd")
const AvatarCatalog = preload("res://scripts/AvatarCatalog.gd")
const LudoCatalog = preload("res://modes/ludo/LudoCatalog.gd")
const Loc = preload("res://scripts/Loc.gd")
const ToonKit = preload("res://scripts/ToonKit.gd")
const ToonStyle = preload("res://scripts/ToonStyle.gd")

const ICON_RULE_DICE: String = "res://assets/ui/toon/icon_rule_dice.png"
const ICON_RULE_CAPTURE: String = "res://assets/ui/toon/icon_rule_capture.png"
const ICON_RULE_SHIELD: String = "res://assets/ui/toon/icon_rule_shield.png"
const ICON_RULE_STAR: String = "res://assets/ui/toon/icon_rule_star.png"

const NEON: Color = Color(0.18, 0.88, 1.0)
const CARD_W: float = 310.0
const CARD_H: float = 408.0
const CARD_GAP: float = 16.0

signal map_selected(board_id: String)
signal profile_requested
signal rank_requested
signal battle_pass_requested
signal shop_requested
signal season_requested
signal pawn_gallery_requested

const PromoPopupScript = preload("res://scripts/PromoPopup.gd")
var _promo_btn: CyberNavBtn = null
var _promo_popup: Control = null
var _promo_auto_done: bool = false

const MAP_HISTORY_CFG: String = "user://settings.cfg"

var _boards: Array = []
var _selected_idx: int = 0
var _selected_board: String = LudoCatalog.DEFAULT_BOARD_ID
var _explicit_board_set: bool = false
var _map_sort_mode: String = "dynamic"
var _last_map_id: String = ""
var _recent_maps: Array[String] = []
var _play_counts: Dictionary = {}
var _popular_ids: Array[String] = []
var _sort_btns: Dictionary = {}
var _cards: Array = []
var _dots: Array = []
var _scroll: ScrollContainer = null
var _track: HBoxContainer = null
var _dots_box: HBoxContainer = null
var _btn_prev: Control = null
var _btn_next: Control = null
var _scroll_tween: Tween = null
var _hint_lbl: Label = null
var _bg_tex: TextureRect = null
var _bg_next_tex: TextureRect = null
var _bg_tween: Tween = null
var _bg_current_id: String = ""
var _bg_atmo: Control = null
var _bg_kb_t: float = 0.0
var _bg_parallax_x: float = 0.0
var _bg_acc_t: float = 0.0
var _bg_tex_cache: Dictionary = {}

# Header refs
var _avatar_ring: PanelContainer = null
var _avatar_tex: TextureRect = null
var _prof_name_l: Label = null
var _home_color_label: Label = null
var _prof_lv_l: Label = null
var _prof_rank_l: Label = null
var _prof_xp_fill: ColorRect = null
var _coin_lbl: Label = null
var _rp_lbl: Label = null
var _lobby_mission_btn: Control = null
var _daily_btn: CyberNavBtn = null
var _daily_modal: Control = null
var _rules_modal: Control = null
var _exit_modal: Control = null
var _settings_layer: Control = null
var _settings_panel: PanelContainer = null
var _lang_btns: Dictionary = {}
var _settings_acct_lbl: Label = null
var _lang_btn: Button = null
var _bgm_btn: Button = null
var _sfx_btn: Button = null
var _bgm_track_btn: Button = null
var _bgm_vol_slider: HSlider = null
var _bgm_vol_lbl: Label = null
var _syncing_bgm_vol: bool = false
var _qa_badge: PanelContainer = null

class GearButton extends Control:
	signal pressed
	var _down: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(56, 56)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_down = (ev as InputEventMouseButton).pressed
			if not _down:
				pressed.emit()
			queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var R: float = minf(size.x, size.y) * 0.5 - 3.0
		var hex := PackedVector2Array()
		for i in range(6):
			var a: float = deg_to_rad(60.0 * float(i) + 30.0)
			hex.append(c + Vector2(cos(a), sin(a)) * R)
		draw_colored_polygon(hex, Color(0.05, 0.13, 0.30, 0.95) if not _down else Color(0.10, 0.24, 0.50, 0.98))
		var loop := hex.duplicate()
		loop.append(hex[0])
		draw_polyline(loop, Color(0.30, 0.90, 1.0, 0.95), 3.0, true)
		# roda gigi
		var teeth: int = 8
		for i in range(teeth):
			var a2: float = TAU * float(i) / float(teeth)
			var d := Vector2(cos(a2), sin(a2))
			draw_line(c + d * (R * 0.50), c + d * (R * 0.66), Color(1, 1, 1), 5.0, true)
		draw_arc(c, R * 0.46, 0.0, TAU, 28, Color(1, 1, 1), 5.0, true)
		draw_circle(c, R * 0.18, Color(0.05, 0.13, 0.30))

# ---------------------------------------------------------------- Tombol ikon heksagon piala/ranking (selaras GearButton)
# Tombol navigasi futuristik bersudut miring (chamfered HUD) untuk MISI · RANK · SHOP di samping profil
class CyberNavBtn extends Control:
	signal pressed
	var icon_kind: String = "misi"
	var label_text: String = "MISI"
	var accent: Color = Color(0.18, 0.88, 1.0)
	var badge_count: int = 0
	var _down: bool = false
	var _hover: bool = false
	var _tex: Texture2D = null

	func _init(kind: String, lbl: String, col: Color) -> void:
		icon_kind = kind
		label_text = lbl
		accent = col
		custom_minimum_size = Vector2(74, 62)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var ipath: String = "res://assets/ui/toon/icon_rule_star.png"
		if kind == "rank":
			ipath = "res://assets/ui/toon/icon_bp_crown.png"
		elif kind == "shop":
			ipath = "res://assets/ui/toon/icon_bp_gems.png"
		elif kind == "hadiah":
			ipath = "res://assets/ui/toon/icon_bp_chest.png"
		if ResourceLoader.exists(ipath):
			_tex = load(ipath) as Texture2D
		mouse_entered.connect(func(): _hover = true; queue_redraw())
		mouse_exited.connect(func(): _hover = false; _down = false; queue_redraw())

	func set_badge(n: int) -> void:
		badge_count = maxi(0, n)
		queue_redraw()

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var mb := ev as InputEventMouseButton
			_down = mb.pressed
			if not _down and Rect2(Vector2.ZERO, size).has_point(mb.position):
				pressed.emit()
			queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 10.0 or h < 10.0:
			return
		var y_off: float = 2.0 if _down else 0.0
		var base_c: Color = ToonStyle.PANEL_BLUE.lightened(0.10) if _hover else ToonStyle.PANEL_BLUE
		if _down:
			base_c = ToonStyle.PANEL_DEEP
		var rim_c: Color = ToonStyle.GOLD if (_hover or badge_count > 0) else ToonStyle.PANEL_LIGHT
		var sb := ToonStyle.sbox(base_c, 16, rim_c, 2, 3 if _down else 6, 4 if not _down else 1)
		sb.draw(get_canvas_item(), Rect2(Vector2(1.0, 1.0 + y_off), Vector2(w - 2.0, h - 2.0 - y_off)))

		if _tex != null:
			var isz: float = 30.0
			draw_texture_rect(_tex, Rect2(Vector2((w - isz) * 0.5, 5.0 + y_off), Vector2(isz, isz)), false)

		var fnt: Font = ThemeDB.fallback_font
		var fs: int = 10
		var tw: float = fnt.get_string_size(label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var tp := Vector2((w - tw) * 0.5, h - 9.0 + y_off)
		draw_string_outline(fnt, tp, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, ToonStyle.INK_BLUE)
		draw_string(fnt, tp, label_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.96, 0.80) if _hover else Color(1, 1, 1))

		if badge_count > 0:
			var bc := Vector2(w - 11.0, 11.0)
			draw_circle(bc, 9.5, Color(0.96, 0.18, 0.28))
			draw_arc(bc, 9.5, 0.0, TAU, 20, Color(1, 1, 1), 1.8, true)
			var btxt: String = str(mini(badge_count, 9))
			var bw: float = fnt.get_string_size(btxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			draw_string(fnt, bc + Vector2(-bw * 0.5, 3.5), btxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1))

class CyberArrowBtn extends Control:
	signal pressed
	var dir: int = -1   # -1 = kiri, +1 = kanan
	var accent: Color = Color(0.18, 0.88, 1.0)
	var _enabled: bool = true
	var _down: bool = false
	var _hover: bool = false
	var _t: float = 0.0
	var _hover_t: float = 0.0
	var _press_t: float = 0.0

	func _init(d: int, col: Color = Color(0.18, 0.88, 1.0)) -> void:
		dir = -1 if d < 0 else 1
		accent = col
		custom_minimum_size = Vector2(54, 114)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func(): _hover = true)
		mouse_exited.connect(func(): _hover = false; _down = false)

	func set_active(v: bool) -> void:
		_enabled = v
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if v else Control.CURSOR_ARROW
		if not v:
			_hover = false
			_down = false
		queue_redraw()

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		var target_h: float = 1.0 if (_hover and _enabled) else 0.0
		var target_p: float = 1.0 if (_down and _enabled) else 0.0
		var nh: float = lerpf(_hover_t, target_h, minf(1.0, delta * 14.0))
		var np: float = lerpf(_press_t, target_p, minf(1.0, delta * 22.0))
		if absf(nh - _hover_t) > 0.002 or absf(np - _press_t) > 0.002:
			_t += delta
			_hover_t = nh
			_press_t = np
			queue_redraw()
		elif _hover_t != target_h or _press_t != target_p:
			_hover_t = target_h
			_press_t = target_p
			queue_redraw()

	func _gui_input(ev: InputEvent) -> void:
		if not _enabled:
			return
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var mb := ev as InputEventMouseButton
			_down = mb.pressed
			if not _down and Rect2(Vector2.ZERO, size).has_point(mb.position):
				pressed.emit()
			queue_redraw()

	func _draw_chevron(tip: Vector2, arm_w: float, arm_h: float, thickness: float, col: Color, glow_col: Color) -> void:
		var d: float = float(dir)
		var pts := PackedVector2Array([
			Vector2(tip.x - d * arm_w, tip.y - arm_h),
			tip,
			Vector2(tip.x - d * arm_w, tip.y + arm_h),
		])
		draw_polyline(pts, Color(glow_col.r, glow_col.g, glow_col.b, glow_col.a * 0.42), thickness + 5.5, true)
		draw_polyline(pts, glow_col, thickness + 2.5, true)
		draw_polyline(pts, col, thickness, true)
		draw_circle(tip, thickness * 0.52, col)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 14.0 or h < 24.0:
			return
		var cy: float = h * 0.5
		var d: float = float(dir)
		var pulse: float = (0.5 + 0.5 * sin(_t * 2.8)) if _enabled else 0.0
		var alpha_mul: float = 1.0 if _enabled else 0.30

		# Siluet sayap cyber-glass aerodinamis dengan cekungan (concave notch) di sisi dalam
		var top_y: float = 9.0
		var bot_y: float = h - 9.0
		var x_tip: float = 6.0 if dir < 0 else (w - 6.0)
		var x_sh: float = 25.0 if dir < 0 else (w - 25.0)
		var x_in: float = (w - 8.0) if dir < 0 else 8.0
		var poly := PackedVector2Array([
			Vector2(x_tip, cy),
			Vector2(x_sh, top_y),
			Vector2(x_in, top_y + 7.0),
			Vector2(x_in - d * 9.0, cy),
			Vector2(x_in, bot_y - 7.0),
			Vector2(x_sh, bot_y),
		])

		# Isi frosted glass translusen
		var bg_alpha: float = (0.56 + 0.22 * _hover_t + 0.16 * _press_t) * alpha_mul
		draw_colored_polygon(poly, Color(0.03, 0.09, 0.22, bg_alpha))

		# Kilau kaca diagonal di separuh atas sayap
		var sheen := PackedVector2Array([
			poly[0],
			poly[1],
			poly[2],
			poly[3],
		])
		var sheen_alpha: float = (0.10 + 0.14 * _hover_t + 0.18 * _press_t) * alpha_mul
		draw_colored_polygon(sheen, Color(accent.r, accent.g, accent.b, sheen_alpha))

		# Multi-layer neon rim glow (aman tidak terpotong batas Control)
		var loop := poly.duplicate()
		loop.append(poly[0])
		var outer_a: float = (0.12 + 0.06 * pulse + 0.14 * _hover_t) * alpha_mul
		var mid_a: float = (0.28 + 0.10 * pulse + 0.22 * _hover_t) * alpha_mul
		var rim_col: Color = accent.lerp(Color(1.0, 1.0, 1.0), 0.20 + 0.35 * _hover_t + 0.45 * _press_t)
		rim_col.a = (0.85 + 0.15 * _hover_t) * alpha_mul
		draw_polyline(loop, Color(accent.r, accent.g, accent.b, outer_a), 8.0, true)
		draw_polyline(loop, Color(accent.r, accent.g, accent.b, mid_a), 4.0, true)
		draw_polyline(loop, rim_col, 1.7, true)

		# Aksen tick sudut HUD kecil (emas-putih lembut selaras judul & dot aktif)
		var tick_col := Color(1.0, 0.90, 0.42, 0.85 * alpha_mul)
		var tick_dx: float = -d * 5.0
		draw_line(Vector2(x_sh, top_y + 1.5), Vector2(x_sh + tick_dx, top_y + 4.5), tick_col, 2.0, true)
		draw_line(Vector2(x_sh, bot_y - 1.5), Vector2(x_sh + tick_dx, bot_y - 4.5), tick_col, 2.0, true)

		# Hero Double-Chevron holografik bercahaya (« / »)
		var shift: float = d * (pulse * 1.6 + _hover_t * 2.5 + _press_t * 3.5)
		var primary_x: float = w * 0.5 + d * 4.0 + shift
		var primary_glow := Color(accent.r, accent.g, accent.b, (0.35 + 0.25 * _hover_t) * alpha_mul)
		var primary_core := Color(0.96, 0.99, 1.0, alpha_mul)
		_draw_chevron(Vector2(primary_x, cy), 11.5, 15.0, 3.2, primary_core, primary_glow)

		var echo_x: float = primary_x - d * (10.5 + pulse * 0.8)
		var echo_col: Color = accent.lightened(0.35)
		echo_col.a = (0.58 + 0.22 * pulse + 0.20 * _hover_t) * alpha_mul
		var echo_glow := Color(accent.r, accent.g, accent.b, 0.22 * alpha_mul)
		_draw_chevron(Vector2(echo_x, cy), 8.5, 10.5, 2.0, echo_col, echo_glow)


class RankButton extends Control:
	signal pressed
	var _down: bool = false

	func _init() -> void:
		custom_minimum_size = Vector2(56, 56)
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_down = (ev as InputEventMouseButton).pressed
			if not _down:
				pressed.emit()
			queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var R: float = minf(size.x, size.y) * 0.5 - 3.0
		var hex := PackedVector2Array()
		for i in range(6):
			var a: float = deg_to_rad(60.0 * float(i) + 30.0)
			hex.append(c + Vector2(cos(a), sin(a)) * R)
		draw_colored_polygon(hex, Color(0.08, 0.14, 0.28, 0.95) if not _down else Color(0.16, 0.24, 0.44, 0.98))
		var loop := hex.duplicate()
		loop.append(hex[0])
		draw_polyline(loop, Color(1.0, 0.82, 0.22, 0.95), 3.0, true)

		# Piala emas di tengah heksagon
		var gold := Color(1.0, 0.82, 0.22)
		var gold_hi := Color(1.0, 0.95, 0.62)
		var cup := PackedVector2Array([
			c + Vector2(-8.5, -8.5),
			c + Vector2(8.5, -8.5),
			c + Vector2(6.2, 1.8),
			c + Vector2(0.0, 5.2),
			c + Vector2(-6.2, 1.8),
		])
		draw_colored_polygon(cup, gold)
		var cup_loop := cup.duplicate()
		cup_loop.append(cup[0])
		draw_polyline(cup_loop, gold_hi, 1.5, true)
		# Pegangan kiri & kanan piala
		draw_arc(c + Vector2(-8.8, -4.5), 3.4, deg_to_rad(90.0), deg_to_rad(270.0), 12, gold, 2.0, true)
		draw_arc(c + Vector2(8.8, -4.5), 3.4, deg_to_rad(-90.0), deg_to_rad(90.0), 12, gold, 2.0, true)
		# Tangkai & alas piala
		draw_line(c + Vector2(0.0, 5.2), c + Vector2(0.0, 9.2), gold, 2.6, true)
		draw_line(c + Vector2(-6.5, 9.8), c + Vector2(6.5, 9.8), gold_hi, 2.8, true)

# ---------------------------------------------------------------- Ikon koin / permata
class CurrencyIcon extends Control:
	var kind: String = "coin"

	func _init(k: String = "coin") -> void:
		kind = k
		custom_minimum_size = Vector2(34, 34)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var R: float = minf(size.x, size.y) * 0.5 - 1.0
		if kind == "gem":
			var pts := PackedVector2Array([c + Vector2(0, -R), c + Vector2(R * 0.92, -R * 0.15), c + Vector2(0, R), c + Vector2(-R * 0.92, -R * 0.15)])
			draw_colored_polygon(pts, Color(0.22, 0.82, 1.0))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -R), c + Vector2(R * 0.92, -R * 0.15), c + Vector2(0, -R * 0.15)]), Color(0.70, 0.96, 1.0))
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -R * 0.15), c + Vector2(0, R), c + Vector2(-R * 0.92, -R * 0.15)]), Color(0.10, 0.52, 0.86))
			var loop := pts.duplicate()
			loop.append(pts[0])
			draw_polyline(loop, Color(1, 1, 1, 0.9), 1.8, true)
		else:
			draw_circle(c, R, Color(0.72, 0.40, 0.04))
			draw_circle(c, R - 1.5, Color(1.0, 0.78, 0.14))
			draw_arc(c, R * 0.66, 0.0, TAU, 28, Color(0.80, 0.50, 0.06), 2.2, true)
			draw_arc(c, R * 0.82, deg_to_rad(200.0), deg_to_rad(300.0), 10, Color(1, 1, 1, 0.7), 2.0, true)

# ---------------------------------------------------------------- Tombol MAIN Hexagon-Bullet 3D Futuristik
class HexBulletButton extends Button:
	var bg_col: Color = Color(0.14, 0.72, 0.44)
	var rim_col: Color = Color(0.55, 1.0, 0.76)
	var selected_glow: bool = true
	var _lbl: Label = null

	func _init(txt: String = "MAIN ▷", bg: Color = Color(0.14, 0.72, 0.44), fs: int = 21, min_sz: Vector2 = Vector2(232, 52), rim: Color = Color(0.55, 1.0, 0.76)) -> void:
		text = txt
		bg_col = bg
		rim_col = rim
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = min_sz
		flat = true
		# Sembunyikan teks bawaan Button (yang tergambar di bawah _draw) dan pakai child Label di atas poligon 3D
		add_theme_font_size_override("font_size", fs)
		add_theme_color_override("font_color", Color(0, 0, 0, 0))
		add_theme_color_override("font_hover_color", Color(0, 0, 0, 0))
		add_theme_color_override("font_pressed_color", Color(0, 0, 0, 0))
		add_theme_color_override("font_focus_color", Color(0, 0, 0, 0))
		add_theme_color_override("font_outline_color", Color(0, 0, 0, 0))
		add_theme_constant_override("outline_size", 0)
		var empty_sb := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", empty_sb)
		add_theme_stylebox_override("hover", empty_sb)
		add_theme_stylebox_override("pressed", empty_sb)
		add_theme_stylebox_override("focus", empty_sb)

		_lbl = Label.new()
		_lbl.text = txt
		_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_lbl.offset_top = -3.0
		_lbl.offset_bottom = -3.0
		_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lbl.add_theme_font_size_override("font_size", fs)
		_lbl.add_theme_color_override("font_color", Color(1, 1, 1))
		_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.14, 0.96))
		_lbl.add_theme_constant_override("outline_size", 6)
		_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.65))
		_lbl.add_theme_constant_override("shadow_offset_y", 2)
		add_child(_lbl)

		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func set_palette(bg: Color, rim: Color, is_sel: bool) -> void:
		bg_col = bg
		rim_col = rim
		selected_glow = is_sel
		queue_redraw()

	func _hex_poly(x0: float, y0: float, w: float, h: float, ch_l: float, ch_r: float) -> PackedVector2Array:
		return PackedVector2Array([
			Vector2(x0, y0 + h * 0.5),
			Vector2(x0 + ch_l, y0),
			Vector2(x0 + w - ch_r, y0),
			Vector2(x0 + w, y0 + h * 0.5),
			Vector2(x0 + w - ch_r, y0 + h),
			Vector2(x0 + ch_l, y0 + h),
		])

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 24.0 or h < 16.0:
			return
		var pressed_now: bool = is_pressed()
		var hovered_now: bool = is_hovered()
		if _lbl != null:
			if _lbl.text != text:
				_lbl.text = text
			var ty: float = 0.0 if pressed_now else -3.0
			_lbl.offset_top = ty
			_lbl.offset_bottom = ty
		var depth: float = 2.0 if pressed_now else 5.0
		var y_off: float = 3.0 if pressed_now else 0.0
		var body_h: float = maxf(14.0, h - 6.0)
		var pad_x: float = 3.0
		var body_w: float = w - pad_x * 2.0
		var ch_l: float = body_h * 0.40
		var ch_r: float = body_h * 0.48

		# 1. Outer futuristic neon aura
		if selected_glow or hovered_now:
			var glow_a: float = 0.26 if hovered_now else 0.18
			var glow_poly := _hex_poly(pad_x - 2.5, y_off - 1.5, body_w + 5.0, body_h + depth + 3.0, ch_l + 2.0, ch_r + 2.0)
			draw_colored_polygon(glow_poly, Color(rim_col.r, rim_col.g, rim_col.b, glow_a))

		# 2. 3D extruded dark metallic base (memberi efek tebal 3D)
		var base_poly := _hex_poly(pad_x, y_off + depth, body_w, body_h, ch_l, ch_r)
		draw_colored_polygon(base_poly, bg_col.darkened(0.58))
		var base_loop := base_poly.duplicate()
		base_loop.append(base_poly[0])
		draw_polyline(base_loop, rim_col.darkened(0.38), 1.8, true)

		# 3. Main hexagon-bullet face
		var face_col: Color = bg_col.lightened(0.14) if hovered_now else (bg_col.darkened(0.10) if pressed_now else bg_col)
		var face_poly := _hex_poly(pad_x, y_off, body_w, body_h, ch_l, ch_r)
		draw_colored_polygon(face_poly, face_col)

		# 4. 3D top specular gloss half (efek bevel kaca/logam futuristik)
		var mid_y: float = y_off + body_h * 0.46
		var top_gloss := PackedVector2Array([
			Vector2(pad_x + 3.0, mid_y),
			Vector2(pad_x + ch_l + 1.0, y_off + 2.0),
			Vector2(pad_x + body_w - ch_r - 1.0, y_off + 2.0),
			Vector2(pad_x + body_w - 3.0, mid_y),
		])
		draw_colored_polygon(top_gloss, Color(1.0, 1.0, 1.0, 0.26 if selected_glow else 0.15))

		# 5. 3D bottom metallic shading strip
		var bot_y: float = y_off + body_h * 0.56
		var bot_shade := PackedVector2Array([
			Vector2(pad_x + 4.0, bot_y),
			Vector2(pad_x + body_w - 4.0, bot_y),
			Vector2(pad_x + body_w - ch_r - 1.0, y_off + body_h - 2.0),
			Vector2(pad_x + ch_l + 1.0, y_off + body_h - 2.0),
		])
		draw_colored_polygon(bot_shade, Color(0.0, 0.02, 0.08, 0.28))

		# 6. Inner cyber frame & left/right tactical chevrons
		var inner_poly := _hex_poly(pad_x + 5.0, y_off + 4.0, body_w - 10.0, body_h - 8.0, ch_l - 3.0, ch_r - 3.0)
		var inner_loop := inner_poly.duplicate()
		inner_loop.append(inner_poly[0])
		draw_polyline(inner_loop, Color(1.0, 1.0, 1.0, 0.24 if selected_glow else 0.12), 1.2, true)

		var cy: float = y_off + body_h * 0.5
		var chev_col := Color(1.0, 1.0, 1.0, 0.58 if selected_glow else 0.30)
		draw_polyline(PackedVector2Array([
			Vector2(pad_x + 12.0, cy - 6.0),
			Vector2(pad_x + 18.0, cy),
			Vector2(pad_x + 12.0, cy + 6.0),
		]), chev_col, 2.0, true)
		draw_polyline(PackedVector2Array([
			Vector2(pad_x + body_w - 14.0, cy - 6.0),
			Vector2(pad_x + body_w - 8.0, cy),
			Vector2(pad_x + body_w - 14.0, cy + 6.0),
		]), chev_col, 2.0, true)

		# 7. Crisp top specular highlight line + outer neon rim
		draw_line(
			Vector2(pad_x + ch_l + 6.0, y_off + 2.5),
			Vector2(pad_x + body_w - ch_r - 6.0, y_off + 2.5),
			Color(1.0, 1.0, 1.0, 0.78 if selected_glow else 0.42),
			2.0,
			true
		)
		var rim_loop := face_poly.duplicate()
		rim_loop.append(face_poly[0])
		var rim_w: float = 2.8 if (selected_glow or hovered_now) else 1.9
		var draw_rim: Color = rim_col.lightened(0.20) if hovered_now else rim_col
		draw_polyline(rim_loop, draw_rim, rim_w, true)

# ---------------------------------------------------------------- Pita heksagon "GAME MODES"
class HexBanner extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(260, 36)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var ch: float = h * 0.5
		var outer := PackedVector2Array([Vector2(0, h * 0.5), Vector2(ch, 0), Vector2(w - ch, 0), Vector2(w, h * 0.5), Vector2(w - ch, h), Vector2(ch, h)])
		draw_colored_polygon(outer, Color(0.03, 0.12, 0.30, 0.94))
		var l1 := outer.duplicate()
		l1.append(outer[0])
		draw_polyline(l1, Color(0.30, 0.90, 1.0, 0.95), 3.0, true)
		var inner := PackedVector2Array([Vector2(8, h * 0.5), Vector2(ch + 2, 5), Vector2(w - ch - 2, 5), Vector2(w - 8, h * 0.5), Vector2(w - ch - 2, h - 5), Vector2(ch + 2, h - 5)])
		var l2 := inner.duplicate()
		l2.append(inner[0])
		draw_polyline(l2, Color(0.30, 0.90, 1.0, 0.30), 1.5, true)

# ---------------------------------------------------------------- Logo THE CUP TIP bersayap emas & mahkota
class WingedLogoArt extends Control:
	var _t: float = 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(360, 74)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.54
		var gold := Color(1.0, 0.80, 0.16)
		var gold_hi := Color(1.0, 0.94, 0.56)
		var orange := Color(1.0, 0.48, 0.08)
		# Sayap emas kiri & kanan (3 bulu bertingkat)
		for side in [-1.0, 1.0]:
			for wi in range(3):
				var y_off: float = -10.0 + float(wi) * 10.0
				var reach: float = 158.0 - float(wi) * 18.0
				var pts := PackedVector2Array([
					Vector2(cx + side * 78.0, cy + y_off - 4.0),
					Vector2(cx + side * reach, cy + y_off - 10.0),
					Vector2(cx + side * (reach - 14.0), cy + y_off + 2.0),
					Vector2(cx + side * 74.0, cy + y_off + 5.0),
				])
				draw_colored_polygon(pts, gold if wi == 0 else (orange if wi == 2 else gold_hi))
		# Mahkota emas di atas logo
		var cr_y: float = cy - 26.0 + sin(_t * 2.8) * 1.5
		var crown := PackedVector2Array([
			Vector2(cx + 26.0, cr_y + 10.0),
			Vector2(cx + 20.0, cr_y - 4.0),
			Vector2(cx + 31.0, cr_y + 2.0),
			Vector2(cx + 38.0, cr_y - 9.0),
			Vector2(cx + 45.0, cr_y + 2.0),
			Vector2(cx + 56.0, cr_y - 4.0),
			Vector2(cx + 50.0, cr_y + 10.0),
		])
		draw_colored_polygon(crown, gold)
		draw_polyline(PackedVector2Array([crown[0], crown[1], crown[2], crown[3], crown[4], crown[5], crown[6], crown[0]]), gold_hi, 1.6, true)
		# Cahaya biru-emas di belakang teks
		draw_circle(Vector2(cx, cy), 46.0, Color(0.18, 0.78, 1.0, 0.14))



# ---------------------------------------------------------------- Latar Poster Map (Cyberpunk Chamfered Card)
class MapPosterArt extends Control:
	var accent: Color
	var is_open: bool
	var is_selected: bool = false
	var _t: float = 0.0

	func _init(ac: Color, open_flag: bool) -> void:
		accent = ac
		is_open = open_flag
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_process(false)

	func _chamfer_poly(rect: Rect2, cut: float) -> PackedVector2Array:
		var x0: float = rect.position.x
		var y0: float = rect.position.y
		var x1: float = rect.end.x
		var y1: float = rect.end.y
		return PackedVector2Array([
			Vector2(x0 + cut, y0),
			Vector2(x1 - cut, y0),
			Vector2(x1, y0 + cut),
			Vector2(x1, y1 - cut),
			Vector2(x1 - cut, y1),
			Vector2(x0 + cut, y1),
			Vector2(x0, y1 - cut),
			Vector2(x0, y0 + cut),
		])

	func _draw() -> void:
		var sz: Vector2 = size
		if sz.x <= 2.0 or sz.y <= 2.0:
			return
		# Vignette gelap bertingkat di separuh bawah agar judul & tombol MAIN ▶ tajam
		for i in range(6):
			var yf: float = 0.50 + float(i) * 0.084
			var a: float = float(i + 1) * 0.15
			draw_rect(Rect2(0.0, sz.y * yf, sz.x, sz.y * 0.10), Color(0.02, 0.04, 0.10, a))
		# Sedikit penggelap jika kartu terkunci
		if not is_open:
			draw_rect(Rect2(Vector2.ZERO, sz), Color(0.02, 0.04, 0.10, 0.36))
		# Bingkai chamfered neon 2-lapis (glow + core)
		var poly: PackedVector2Array = _chamfer_poly(Rect2(2.0, 2.0, sz.x - 4.0, sz.y - 4.0), 18.0)
		var closed := PackedVector2Array(poly)
		closed.append(poly[0])
		var glow_a: float = 0.52 if is_selected else 0.28
		var core_col: Color = accent.lightened(0.35) if is_selected else accent
		draw_polyline(closed, Color(accent.r, accent.g, accent.b, glow_a), 8.0 if is_selected else 5.0, true)
		draw_polyline(closed, core_col, 3.0 if is_selected else 2.2, true)



class DynamicBgAtmosphere extends Control:
	var _style: String = "cyber"
	var _t: float = 0.0
	var _acc: float = 0.0
	var _parts: Array = []
	var _tod_tint: Color = Color(0.0, 0.0, 0.0, 0.0)

	func _init() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_init_time_tint()
		_seed_particles()

	func _init_time_tint() -> void:
		var h: int = int(Time.get_time_dict_from_system().get("hour", 12))
		if h >= 5 and h <= 10:
			_tod_tint = Color(0.18, 0.52, 0.90, 0.07)   # Pagi cerah
		elif h >= 16 and h <= 18:
			_tod_tint = Color(0.95, 0.45, 0.14, 0.09)   # Sore senja hangat
		elif h >= 19 or h <= 4:
			_tod_tint = Color(0.06, 0.04, 0.22, 0.12)   # Malam neon pekat
		else:
			_tod_tint = Color(0.0, 0.0, 0.0, 0.0)

	func _seed_particles() -> void:
		_parts.clear()
		for i in range(16):
			_parts.append({
				"x": randf(),
				"y": randf(),
				"r": randf_range(1.6, 5.2),
				"spd": randf_range(0.014, 0.048),
				"phase": randf_range(0.0, TAU),
				"drift": randf_range(0.008, 0.028),
				"ci": i % 3,
			})

	func set_board_theme(bid: String) -> void:
		var s: String = bid.strip_edges().to_lower()
		if s in ["candi_nusantara", "rumah_adat", "pulau_senja", "sawah_padi", "kastil_penyihir", "hutan_naga", "pasar_apung", "hutan_jamur"]:
			_style = "firefly"
		elif s in ["candy_lollipop", "samudra_karang", "raja_ampat"]:
			_style = "bubbles"
		elif s in ["copper_lab", "royal_gold", "bromo_lava"]:
			_style = "embers"
		elif s in ["kutub_kristal", "taman_sakura"]:
			_style = "snow"
		else:
			_style = "cyber"

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_acc += delta
		if _acc < 0.05:
			return
		var dt: float = _acc
		_acc = 0.0
		_t += dt
		for p_v in _parts:
			var p: Dictionary = p_v as Dictionary
			if _style == "snow":
				p["y"] = float(p["y"]) + float(p["spd"]) * dt
				p["x"] = float(p["x"]) + sin(_t * 1.1 + float(p["phase"])) * float(p["drift"]) * dt
				if float(p["y"]) > 1.05:
					p["y"] = -0.05
					p["x"] = randf()
			else:
				p["y"] = float(p["y"]) - float(p["spd"]) * dt
				p["x"] = float(p["x"]) + sin(_t * 0.9 + float(p["phase"])) * float(p["drift"]) * dt
				if float(p["y"]) < -0.05:
					p["y"] = 1.05
					p["x"] = randf()
			if float(p["x"]) < -0.05:
				p["x"] = 1.05
			elif float(p["x"]) > 1.05:
				p["x"] = -0.05
		queue_redraw()

	func _draw() -> void:
		var sz: Vector2 = size
		if sz.x <= 2.0 or sz.y <= 2.0:
			return
		if _tod_tint.a > 0.001:
			draw_rect(Rect2(Vector2.ZERO, sz), _tod_tint)
		for p_v in _parts:
			var p: Dictionary = p_v as Dictionary
			var pos := Vector2(float(p["x"]) * sz.x, float(p["y"]) * sz.y)
			var r: float = float(p["r"])
			var pulse: float = 0.55 + 0.45 * sin(_t * 2.4 + float(p["phase"]))
			var ci: int = int(p["ci"])
			if _style == "firefly":
				var c := Color(1.0, 0.86, 0.34, 0.18 * pulse) if ci != 2 else Color(1.0, 0.64, 0.24, 0.16 * pulse)
				draw_circle(pos, r * 2.6, c)
				draw_circle(pos, r * 0.72, Color(1.0, 0.96, 0.72, 0.78 * pulse))
			elif _style == "bubbles":
				var bc := Color(1.0, 0.62, 0.86, 0.22) if ci == 0 else (Color(0.55, 0.92, 1.0, 0.22) if ci == 1 else Color(1.0, 0.92, 0.56, 0.22))
				draw_circle(pos, r * 2.1, bc)
				draw_arc(pos, r * 2.1, 0.0, TAU, 16, Color(1.0, 1.0, 1.0, 0.42 * pulse), 1.2)
				draw_circle(pos + Vector2(-r * 0.7, -r * 0.7), maxf(1.0, r * 0.45), Color(1.0, 1.0, 1.0, 0.55))
			elif _style == "embers":
				var ec := Color(1.0, 0.54, 0.14, 0.24 * pulse) if ci != 2 else Color(1.0, 0.84, 0.26, 0.24 * pulse)
				draw_circle(pos, r * 2.0, ec)
				draw_circle(pos, r * 0.65, Color(1.0, 0.92, 0.65, 0.82 * pulse))
			elif _style == "snow":
				draw_circle(pos, r * 1.4, Color(0.84, 0.96, 1.0, 0.18 * pulse))
				draw_circle(pos, r * 0.75, Color(1.0, 1.0, 1.0, 0.68 * pulse))
			else:
				var sc := Color(0.24, 0.88, 1.0, 0.20 * pulse) if ci == 0 else (Color(0.68, 0.46, 1.0, 0.20 * pulse) if ci == 1 else Color(0.95, 0.98, 1.0, 0.18 * pulse))
				draw_circle(pos, r * 2.2, sc)
				draw_circle(pos, r * 0.65, Color(0.92, 0.98, 1.0, 0.76 * pulse))

# ---------------------------------------------------------------- LIFECYCLE
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	PlayerProfile.ensure_initialized()
	_load_map_history()
	_boards = _load_all_boards()
	if not _explicit_board_set and _last_map_id != "":
		for b_v in _boards:
			var bd: Dictionary = b_v as Dictionary
			if String(bd.get("id", "")) == _last_map_id and bool((bd.get("lock", {}) as Dictionary).get("unlocked", true)):
				_selected_board = _last_map_id
				break
	_build_ui()
	_connect_signals()
	_rebuild_cards()
	refresh_profile_badge()
	_refresh_lobby_badges()
	_refresh_qa_badge()
	_apply_language()
	call_deferred("_select_board_by_index", _find_board_idx(_selected_board), false)
	var am: Node = get_node_or_null("/root/AnalyticsManager")
	if am != null and am.has_method("ensure_notification_permission_once"):
		am.call_deferred("ensure_notification_permission_once")
	_refresh_promo_btn()
	get_tree().create_timer(0.9).timeout.connect(_try_auto_promo, CONNECT_ONE_SHOT)

func _exit_tree() -> void:
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and dlc.has_signal("dlc_updated") and dlc.is_connected("dlc_updated", Callable(self, "_on_dlc_updated")):
		dlc.disconnect("dlc_updated", Callable(self, "_on_dlc_updated"))
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc != null:
		for sig_cb in [
			["profile_bootstrapped", "_on_rc_profile_updated"],
			["profile_synced", "_on_rc_profile_updated"],
			["leaderboard_loaded", "_on_rc_data_synced"],
			["sync_completed", "_on_rc_data_synced"],
			["missions_loaded", "_on_rc_missions_synced"],
			["mission_claimed", "_on_rc_mission_claimed"],
			["item_purchased", "_on_rc_item_purchased"],
		]:
			var sn: String = String(sig_cb[0])
			var cb := Callable(self, String(sig_cb[1]))
			if rc.has_signal(sn) and rc.is_connected(sn, cb):
				rc.disconnect(sn, cb)

func _connect_signals() -> void:
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and dlc.has_signal("dlc_updated") and not dlc.is_connected("dlc_updated", Callable(self, "_on_dlc_updated")):
		dlc.connect("dlc_updated", Callable(self, "_on_dlc_updated"))
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc != null:
		for sig_cb in [
			["profile_bootstrapped", "_on_rc_profile_updated"],
			["profile_synced", "_on_rc_profile_updated"],
			["leaderboard_loaded", "_on_rc_data_synced"],
			["sync_completed", "_on_rc_data_synced"],
			["missions_loaded", "_on_rc_missions_synced"],
			["mission_claimed", "_on_rc_mission_claimed"],
			["item_purchased", "_on_rc_item_purchased"],
		]:
			var sn: String = String(sig_cb[0])
			var cb := Callable(self, String(sig_cb[1]))
			if rc.has_signal(sn) and not rc.is_connected(sn, cb):
				rc.connect(sn, cb)

func _on_dlc_updated() -> void:
	_boards = _load_all_boards()
	_rebuild_cards()
	_select_board_by_index(_find_board_idx(_selected_board), false)
	_refresh_qa_badge()
	_refresh_promo_btn()
	_try_auto_promo()

# ---------------------------------------------------------------- POPUP PROMO / EVENT (live dari Studio → config_promo)
func _refresh_promo_btn() -> void:
	if _promo_btn == null or not is_instance_valid(_promo_btn):
		return
	var n: int = PromoPopupScript.load_promos().size()
	_promo_btn.visible = n > 0
	_promo_btn.set_badge(n)
	_promo_btn.queue_redraw()

func _try_auto_promo() -> void:
	if _promo_auto_done or not is_inside_tree():
		return
	if _promo_popup != null and is_instance_valid(_promo_popup):
		return
	# Jangan menumpuk di atas modal lain yang sedang terbuka
	for m in [_daily_modal, _rules_modal, _exit_modal]:
		if m != null and is_instance_valid(m):
			return
	var list: Array = PromoPopupScript.pick_auto_promos()
	if list.is_empty():
		return
	_promo_auto_done = true
	_open_promo_popup(list)

func _open_promo_popup(list: Array = []) -> void:
	if list.is_empty():
		list = PromoPopupScript.load_promos()
	if list.is_empty():
		return
	if _promo_popup != null and is_instance_valid(_promo_popup):
		_promo_popup.queue_free()
	var pp: Control = PromoPopupScript.new()
	pp.call("setup", list, 0)
	add_child(pp)
	_promo_popup = pp
	pp.connect("action_requested", _on_promo_action)
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx != null and sfx.has_method("play_ui"):
		sfx.call("play_ui", "open")

func _on_promo_action(action: String, param: String) -> void:
	match action:
		"shop":
			shop_requested.emit()
		"season", "battle_pass":
			season_requested.emit()
		"missions", "misi":
			battle_pass_requested.emit()
		"rank", "leaderboard":
			rank_requested.emit()
		"profile":
			profile_requested.emit()
		"pawns", "pawn_gallery":
			pawn_gallery_requested.emit()
		"daily":
			_open_daily_reward_modal()
		"map", "game":
			var found: int = -1
			for i in range(_boards.size()):
				if String((_boards[i] as Dictionary).get("id", "")) == param:
					found = i
					break
			if found >= 0:
				_select_board_by_index(found, true)
				_activate_board(_boards[found] as Dictionary)
			elif not _boards.is_empty():
				_activate_board(_boards[_selected_idx] as Dictionary)
		"url":
			if param.begins_with("https://") or param.begins_with("http://"):
				OS.shell_open(param)
		_:
			pass

func _refresh_qa_badge() -> void:
	var dlc: Node = get_node_or_null("/root/DlcManager")
	var qa_on: bool = dlc != null and dlc.has_method("is_qa_mode") and bool(dlc.call("is_qa_mode"))
	var qa_baked: bool = dlc != null and dlc.has_method("is_qa_build") and bool(dlc.call("is_qa_build"))
	if not qa_on:
		if _qa_badge != null:
			_qa_badge.visible = false
		return
	if _qa_badge == null:
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		p.offset_left = 14
		p.offset_top = -40
		p.offset_right = 230
		p.offset_bottom = -10
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.68, 0.14, 0.78, 0.90)
		sb.border_color = Color(1.0, 0.84, 0.25, 0.95)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(10)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		p.add_theme_stylebox_override("panel", sb)
		var l := Label.new()
		l.name = "QaLbl"
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", Color(1.0, 0.97, 0.85))
		p.add_child(l)
		add_child(p)
		_qa_badge = p
	var lbl: Label = _qa_badge.get_node_or_null("QaLbl") as Label
	if lbl != null:
		lbl.text = "QA BUILD · DLC REVIEW" if qa_baked else "QA PREVIEW · DLC REVIEW"
	_qa_badge.visible = true

func _on_rc_profile_updated(_ok: bool, _pl: Dictionary) -> void:
	refresh_profile_badge()
	_boards = _load_all_boards()
	_rebuild_cards()
	_select_board_by_index(_find_board_idx(_selected_board), false)
	_refresh_lobby_badges()

func _on_rc_data_synced(_ok: bool, _data: Dictionary) -> void:
	refresh_profile_badge()
	_refresh_lobby_badges()
	_boards = _load_all_boards()
	_rebuild_cards()
	_refresh_carousel()

func _on_rc_mission_claimed(_ok: bool, _mid: String, _rxp: int, _rrp: int) -> void:
	_on_rc_data_synced(_ok, {})

func _on_rc_item_purchased(_ok: bool, _item_id: String, _msg: String) -> void:
	_on_rc_data_synced(_ok, {})

func _on_rc_missions_synced(_ok: bool, _missions: Array, _day_key: String) -> void:
	_refresh_lobby_badges()

func _refresh_lobby_badges() -> void:
	if _lobby_mission_btn != null and _lobby_mission_btn.has_method("set_badge"):
		var rc: Node = get_node_or_null("/root/RankingClient")
		var n: int = int(rc.call("claimable_missions_count")) if (rc != null and rc.has_method("claimable_missions_count")) else 0
		_lobby_mission_btn.call("set_badge", n)

func set_selected_board(bid: String) -> void:
	var clean: String = bid.strip_edges()
	if clean != "":
		_explicit_board_set = true
		_selected_board = clean
	if not _cards.is_empty():
		_select_board_by_index(_find_board_idx(_selected_board), false)

func _find_board_idx(bid: String) -> int:
	for i in range(_boards.size()):
		if String((_boards[i] as Dictionary).get("id", "")) == bid:
			return i
	return 0

func _load_map_history() -> void:
	_last_map_id = ""
	_recent_maps.clear()
	_play_counts.clear()
	_map_sort_mode = "dynamic"
	var cfg := ConfigFile.new()
	if cfg.load(MAP_HISTORY_CFG) != OK:
		return
	_last_map_id = String(cfg.get_value("ludo_maps", "last_map_id", "")).strip_edges()
	var mode_s: String = String(cfg.get_value("ludo_maps", "sort_mode", "dynamic")).strip_edges().to_lower()
	if mode_s in ["dynamic", "recent", "popular"]:
		_map_sort_mode = mode_s
	var rec_v: Variant = cfg.get_value("ludo_maps", "recent_maps", [])
	if rec_v is Array or rec_v is PackedStringArray:
		for item in rec_v:
			var s: String = String(item).strip_edges()
			if s != "" and not _recent_maps.has(s):
				_recent_maps.append(s)
	var cnt_v: Variant = cfg.get_value("ludo_maps", "play_counts", {})
	if cnt_v is Dictionary:
		for k in (cnt_v as Dictionary).keys():
			_play_counts[String(k)] = int((cnt_v as Dictionary)[k])

func _save_map_history() -> void:
	var cfg := ConfigFile.new()
	cfg.load(MAP_HISTORY_CFG)
	cfg.set_value("ludo_maps", "last_map_id", _last_map_id)
	cfg.set_value("ludo_maps", "sort_mode", _map_sort_mode)
	cfg.set_value("ludo_maps", "recent_maps", _recent_maps)
	cfg.set_value("ludo_maps", "play_counts", _play_counts)
	cfg.save(MAP_HISTORY_CFG)

func _record_map_played(bid: String) -> void:
	var clean: String = bid.strip_edges()
	if clean == "":
		return
	_last_map_id = clean
	var idx: int = _recent_maps.find(clean)
	if idx >= 0:
		_recent_maps.remove_at(idx)
	_recent_maps.insert(0, clean)
	if _recent_maps.size() > 10:
		_recent_maps.resize(10)
	_play_counts[clean] = int(_play_counts.get(clean, 0)) + 1
	_save_map_history()

func _get_board_downloads(bid: String) -> int:
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and dlc.has_method("get_package"):
		var pkg: Dictionary = dlc.call("get_package", bid) as Dictionary
		if not pkg.is_empty():
			return maxi(0, int(pkg.get("downloads", 0)))
	return 0

func _set_sort_mode(mode: String) -> void:
	if not (mode in ["dynamic", "recent", "popular"]):
		return
	if _map_sort_mode == mode:
		return
	_map_sort_mode = mode
	_save_map_history()
	_refresh_sort_btns()
	_boards = _load_all_boards()
	_rebuild_cards()
	_select_board_by_index(0, true)

func _refresh_sort_btns() -> void:
	for k in _sort_btns.keys():
		var btn: Button = _sort_btns[k] as Button
		if btn == null:
			continue
		var active: bool = String(k) == _map_sort_mode
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(8)
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 3
		sb.content_margin_bottom = 3
		if active:
			sb.bg_color = Color(0.10, 0.42, 0.58, 0.96)
			sb.border_color = Color(0.45, 0.95, 1.0, 0.95)
			sb.set_border_width_all(2)
			btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
		else:
			sb.bg_color = Color(0.05, 0.10, 0.20, 0.78)
			sb.border_color = Color(0.24, 0.44, 0.62, 0.55)
			sb.set_border_width_all(1)
			btn.add_theme_color_override("font_color", Color(0.68, 0.84, 0.96))
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)

func _load_all_boards() -> Array:
	var out: Array = []
	var raw_ids: Array = LudoCatalog.list_board_ids()
	var pop_candidates: Array = []
	for ci in range(raw_ids.size()):
		var bid: String = String(raw_ids[ci])
		var li: Dictionary = LudoCatalog.get_lock_info(bid)
		var bdef: Dictionary = LudoCatalog.load_board(bid)
		var rules: Dictionary = bdef.get("rules", {}) as Dictionary
		var dl_count: int = _get_board_downloads(bid)
		var local_plays: int = int(_play_counts.get(bid, 0))
		var pop_score: int = dl_count + local_plays * 5
		var rec_idx: int = _recent_maps.find(bid)
		var unlocked: bool = bool(li.get("unlocked", true))
		var item: Dictionary = {
			"id": bid,
			"title": LudoCatalog.get_board_title(bid),
			"subtitle": LudoCatalog.get_board_subtitle(bid),
			"category": _board_category(bid, li),
			"accent": _board_accent(bid),
			"lock": li,
			"rules": rules,
			"catalog_idx": ci,
			"downloads": dl_count,
			"play_count": local_plays,
			"pop_score": pop_score,
			"recent_idx": rec_idx,
			"unlocked": unlocked,
		}
		out.append(item)
		if unlocked and pop_score > 0:
			pop_candidates.append(item)

	# Hitung 3 map terpopuler (berdasarkan downloads DLC + frekuensi main lokal)
	pop_candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa: int = int(a.get("pop_score", 0))
		var sb: int = int(b.get("pop_score", 0))
		if sa != sb:
			return sa > sb
		return int(a.get("catalog_idx", 0)) < int(b.get("catalog_idx", 0))
	)
	_popular_ids.clear()
	for i in range(mini(3, pop_candidates.size())):
		_popular_ids.append(String((pop_candidates[i] as Dictionary).get("id", "")))

	# Urutkan papan sesuai mode dinamis / terakhir / populer
	var sort_mode: String = _map_sort_mode
	var last_id: String = _last_map_id
	var pop_set: Array[String] = _popular_ids
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ua: bool = bool(a.get("unlocked", true))
		var ub: bool = bool(b.get("unlocked", true))
		if ua != ub:
			return ua
		var ida: String = String(a.get("id", ""))
		var idb: String = String(b.get("id", ""))
		var ra: int = int(a.get("recent_idx", -1))
		var rb: int = int(b.get("recent_idx", -1))
		var pa: int = int(a.get("pop_score", 0))
		var pb: int = int(b.get("pop_score", 0))
		var ca: int = int(a.get("catalog_idx", 0))
		var cb: int = int(b.get("catalog_idx", 0))
		if sort_mode == "recent":
			var has_ra: bool = ra >= 0
			var has_rb: bool = rb >= 0
			if has_ra != has_rb:
				return has_ra
			if has_ra and ra != rb:
				return ra < rb
			var pca: int = int(a.get("play_count", 0))
			var pcb: int = int(b.get("play_count", 0))
			if pca != pcb:
				return pca > pcb
			return ca < cb
		elif sort_mode == "popular":
			if pa != pb:
				return pa > pb
			return ca < cb
		else:
			# Mode Hybrid ("dynamic"): Terakhir -> Riwayat Baru -> Top 3 Populer -> Katalog
			if (ida == last_id) != (idb == last_id):
				return ida == last_id
			var has_ra: bool = ra >= 0
			var has_rb: bool = rb >= 0
			if has_ra != has_rb:
				return has_ra
			if has_ra and ra != rb:
				return ra < rb
			var is_pa: bool = pop_set.has(ida)
			var is_pb: bool = pop_set.has(idb)
			if is_pa != is_pb:
				return is_pa
			if is_pa and pa != pb:
				return pa > pb
			return ca < cb
	)
	return out

func _board_category(bid: String, li: Dictionary) -> String:
	if not bool(li.get("unlocked", true)):
		var b: String = String(li.get("badge", "DLC"))
		return b.to_upper() if b != "" else Loc.t("ludo.locked", "TERKUNCI")
	if LudoCatalog.is_dlc_board(bid):
		return "★ DLC MAP · PAPAN 3D"
	match bid:
		"samudra_karang":
			return "SAMUDRA · PAPAN 3D"
		"istana_langit":
			return "TANGGA 3D · ISTANA LANGIT"
		"kutub_kristal":
			return "AURORA ES · PAPAN 3D"
		"sky_island":
			return "KLASIK · PAPAN 3D"
		"candi_nusantara":
			return "CANDI · PAPAN 3D"
		"sawah_padi":
			return "SAWAH · PAPAN 3D"
		"rumah_adat":
			return "NUSANTARA · PAPAN 3D"
		"candy_lollipop":
			return "CANDY · PAPAN 3D"
		"copper_lab":
			return "STEAMPUNK · PAPAN 3D"
		"royal_gold":
			return "ROYAL · PAPAN 3D"
		"neon_nexus":
			return "CYBER · PAPAN 3D"
		"kastil_penyihir":
			return "SIHIR · PAPAN 3D"
		"hutan_naga":
			return "RIMBA · PAPAN 3D"
		"bromo_lava":
			return "VULKANIK · PAPAN 3D"
		"pasar_apung":
			return "NUSANTARA · PAPAN 3D"
		"taman_sakura":
			return "SAKURA · PAPAN 3D"
		"raja_ampat":
			return "TROPIS · PAPAN 3D"
		"hutan_jamur":
			return "FANTASI · PAPAN 3D"
	return "ARENA · PAPAN 3D"

func _board_accent(bid: String) -> Color:
	match bid:
		"samudra_karang":
			return Color(0.14, 0.94, 0.86)
		"kutub_kristal":
			return Color(0.42, 0.94, 1.0)
		"kastil_penyihir":
			return Color(1.0, 0.82, 0.36)
		"hutan_naga":
			return Color(0.49, 1.0, 0.69)
		"bromo_lava":
			return Color(1.0, 0.48, 0.16)
		"pasar_apung":
			return Color(1.0, 0.78, 0.30)
		"taman_sakura":
			return Color(1.0, 0.56, 0.74)
		"raja_ampat":
			return Color(0.18, 0.92, 0.84)
		"hutan_jamur":
			return Color(0.36, 0.96, 0.74)
		"sky_island":
			return Color(0.18, 0.88, 1.0)
		"candi_nusantara":
			return Color(0.22, 0.88, 0.56)
		"sawah_padi":
			return Color(0.72, 0.84, 0.24)
		"rumah_adat":
			return Color(0.92, 0.34, 0.26)
		"candy_lollipop":
			return Color(1.0, 0.36, 0.74)
		"copper_lab":
			return Color(0.98, 0.60, 0.16)
		"royal_gold":
			return Color(1.0, 0.84, 0.20)
		"neon_nexus":
			return Color(0.68, 0.36, 1.0)
	return Color(0.20, 0.90, 0.62)

func refresh_profile_badge() -> void:
	if _prof_name_l != null:
		_prof_name_l.text = PlayerProfile.player_name()
	if _prof_lv_l != null:
		_prof_lv_l.text = "★ LV.%d" % PlayerProfile.level()
	if _prof_rank_l != null:
		_prof_rank_l.text = "· " + PlayerProfile.rank_title()
	if _avatar_tex != null:
		_avatar_tex.texture = AvatarCatalog.load_avatar(PlayerProfile.avatar_id())
	if _avatar_ring != null:
		_avatar_ring.add_theme_stylebox_override("panel", _neon_box(Color(0.06, 0.18, 0.44), 27, AvatarCatalog.frame_color(PlayerProfile.frame_id()), 3, 0.55))
	if _coin_lbl != null:
		_coin_lbl.text = "VP " + PlayerWallet.fmt(PlayerProfile.vp_total())
	if _rp_lbl != null:
		_rp_lbl.text = "PTS " + PlayerWallet.fmt(PlayerProfile.rank_points())
	if _prof_xp_fill != null:
		var rc: Node = get_node_or_null("/root/RankingClient")
		var frac: float = 0.55
		if rc != null and rc.has_method("level_progress_ratio"):
			frac = clampf(float(rc.call("level_progress_ratio")), 0.08, 1.0)
		_prof_xp_fill.custom_minimum_size = Vector2(maxf(12.0, 148.0 * frac), 4.0)
	_refresh_settings_acct()

func _neon_box(bg: Color, radius: int, border: Color, bw: int, glow: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.set_border_width_all(bw)
	if glow > 0.0:
		sb.shadow_color = Color(border.r, border.g, border.b, glow)
		sb.shadow_size = 5
	return sb

func _currency_pill(kind: String, amount: int) -> Control:
	var pn := PanelContainer.new()
	pn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pn.custom_minimum_size = Vector2(0, 44)
	var rim: Color = Color(1.0, 0.80, 0.22, 0.88) if kind == "coin" else Color(NEON.r, NEON.g, NEON.b, 0.88)
	var sb: StyleBoxFlat = ToonStyle.sbox(ToonStyle.PANEL_DEEP, 22, ToonStyle.GOLD if kind == "coin" else ToonStyle.PANEL_LIGHT, 3, 5, 5)
	sb.content_margin_left = 8; sb.content_margin_right = 6
	sb.content_margin_top = 4; sb.content_margin_bottom = 4
	pn.add_theme_stylebox_override("panel", sb)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 7)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	pn.add_child(hb)
	var ico := CurrencyIcon.new(kind)
	ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(ico)
	var prefix_txt: String = "VP " if kind == "coin" else "PTS "
	var lbl := UiTheme.label(prefix_txt + PlayerWallet.fmt(amount), 15, Color(1, 1, 1), 4)
	lbl.custom_minimum_size = Vector2(72, 0)
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if kind == "coin":
		_coin_lbl = lbl
	else:
		_rp_lbl = lbl
	hb.add_child(lbl)
	var plus := Button.new()
	plus.text = "+"
	plus.focus_mode = Control.FOCUS_NONE
	plus.custom_minimum_size = Vector2(28, 28)
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	plus.add_theme_font_size_override("font_size", 18)
	plus.add_theme_color_override("font_color", Color(1, 1, 1))
	for st in ["normal", "hover", "pressed"]:
		plus.add_theme_stylebox_override(st, _neon_box(Color(0.10, 0.64, 0.96) if st != "pressed" else Color(0.06, 0.42, 0.70), 14, Color(0.75, 0.96, 1.0), 2, 0.0))
	plus.pressed.connect(func():
		if kind == "coin":
			shop_requested.emit()
		else:
			rank_requested.emit()
	)
	hb.add_child(plus)
	return pn


# ---------------------------------------------------------------- BUILD UI (1:1 THE CUP TIP)
func _build_ui() -> void:
	# 0. Latar Dinamis Mengikuti Map Terpilih (crossfade halus)
	_bg_tex = TextureRect.new()
	_bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/ludo/bg_sky_island.jpg"):
		_bg_tex.texture = load("res://assets/ludo/bg_sky_island.jpg") as Texture2D
	elif ResourceLoader.exists("res://assets/submenu_bg.jpg"):
		_bg_tex.texture = load("res://assets/submenu_bg.jpg") as Texture2D
	add_child(_bg_tex)

	_bg_next_tex = TextureRect.new()
	_bg_next_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_next_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_next_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_next_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_next_tex.modulate.a = 0.0
	add_child(_bg_next_tex)

	var scrim := ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.02, 0.04, 0.12, 0.32)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	_bg_atmo = DynamicBgAtmosphere.new()
	add_child(_bg_atmo)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_child(root)

	# 1. HEADER BAR (Profil Kiri + MISI/RANK/SHOP · Logo 3D LUDO Bersayap Tengah · Gear/Rank/VP/PTS Kanan)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(header)

	# Profile Chip neon kiri
	var prof_chip := PanelContainer.new()
	prof_chip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var chip_sb: StyleBoxFlat = ToonStyle.sbox(ToonStyle.PANEL_BLUE, 26, ToonStyle.GOLD, 3, 5, 6)
	chip_sb.content_margin_left = 7; chip_sb.content_margin_right = 14
	chip_sb.content_margin_top = 6; chip_sb.content_margin_bottom = 6
	prof_chip.add_theme_stylebox_override("panel", chip_sb)
	header.add_child(prof_chip)

	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 10)
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	prof_chip.add_child(ph)

	var av_ring := PanelContainer.new()
	_avatar_ring = av_ring
	av_ring.custom_minimum_size = Vector2(54, 54)
	av_ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	av_ring.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	av_ring.add_theme_stylebox_override("panel", _neon_box(Color(0.06, 0.18, 0.44), 27, AvatarCatalog.frame_color(PlayerProfile.frame_id()), 3, 0.55))
	ph.add_child(av_ring)
	_avatar_tex = TextureRect.new()
	_avatar_tex.texture = AvatarCatalog.load_avatar(PlayerProfile.avatar_id())
	_avatar_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_avatar_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_avatar_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	av_ring.add_child(_avatar_tex)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 3)
	pv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ph.add_child(pv)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	name_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	pv.add_child(name_row)
	_prof_name_l = UiTheme.label(PlayerProfile.player_name(), 17, Color(1, 1, 1), 5)
	_prof_name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_row.add_child(_prof_name_l)
	_home_color_label = UiTheme.pill("BIRU", Color(0.09, 0.24, 0.58), Color(1, 1, 1))
	_home_color_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_row.add_child(_home_color_label)

	var rank_row := HBoxContainer.new()
	rank_row.add_theme_constant_override("separation", 6)
	rank_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	pv.add_child(rank_row)
	_prof_lv_l = UiTheme.label("LV.%d" % PlayerProfile.level(), 12, ToonStyle.GOLD, 4)
	_prof_lv_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	rank_row.add_child(_prof_lv_l)
	_prof_rank_l = UiTheme.label("· " + PlayerProfile.rank_title(), 12, Color(0.56, 0.88, 1.0), 3)
	_prof_rank_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	rank_row.add_child(_prof_rank_l)

	var xp_bg := PanelContainer.new()
	xp_bg.custom_minimum_size = Vector2(152, 6)
	var xp_bg_sb := StyleBoxFlat.new()
	xp_bg_sb.bg_color = Color(0.04, 0.11, 0.24, 0.95)
	xp_bg_sb.set_corner_radius_all(3)
	xp_bg.add_theme_stylebox_override("panel", xp_bg_sb)
	pv.add_child(xp_bg)
	_prof_xp_fill = ColorRect.new()
	_prof_xp_fill.color = Color(0.18, 0.86, 1.0, 0.95)
	_prof_xp_fill.custom_minimum_size = Vector2(90, 4)
	_prof_xp_fill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_prof_xp_fill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xp_bg.add_child(_prof_xp_fill)

	UiTheme.ignore_mouse(prof_chip)
	UiTheme.make_tap(prof_chip, func(): profile_requested.emit())

	# 3 Tombol CyberNavBtn: MISI · RANK · SHOP
	var left_nav := HBoxContainer.new()
	left_nav.add_theme_constant_override("separation", 6)
	left_nav.alignment = BoxContainer.ALIGNMENT_BEGIN
	left_nav.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	header.add_child(left_nav)

	var mission_btn := CyberNavBtn.new("misi", "MISI", Color(0.14, 0.94, 0.62))
	mission_btn.pressed.connect(func(): battle_pass_requested.emit())
	left_nav.add_child(mission_btn)
	_lobby_mission_btn = mission_btn

	var season_btn := CyberNavBtn.new("rank", "SEASON", Color(1.0, 0.82, 0.20))
	season_btn.pressed.connect(func(): season_requested.emit())
	left_nav.add_child(season_btn)

	var shop_btn := CyberNavBtn.new("shop", "SHOP", Color(0.20, 0.88, 1.0))
	shop_btn.pressed.connect(func(): shop_requested.emit())
	left_nav.add_child(shop_btn)


	var daily_btn := CyberNavBtn.new("hadiah", "HADIAH", Color(1.0, 0.42, 0.78))
	daily_btn.badge_count = 1 if bool(PlayerProfile.daily_status().get("can_claim", false)) else 0
	daily_btn.pressed.connect(_open_daily_reward_modal)
	left_nav.add_child(daily_btn)
	_daily_btn = daily_btn

	var promo_btn := CyberNavBtn.new("promo", "PROMO", Color(1.0, 0.56, 0.18))
	promo_btn.pressed.connect(func(): _open_promo_popup())
	promo_btn.visible = false
	left_nav.add_child(promo_btn)
	_promo_btn = promo_btn

	# Tengah: Logo 3D LUDO Bersayap Emas + Mahkota + Pita HexBanner "PILIH MAP LUDO"
	var logo_stack := VBoxContainer.new()
	logo_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	logo_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	logo_stack.add_theme_constant_override("separation", 2)
	header.add_child(logo_stack)

	var logo_box := Control.new()
	logo_box.custom_minimum_size = Vector2(310, 96)
	logo_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	logo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	logo_stack.add_child(logo_box)
	if ResourceLoader.exists("res://assets/logo_header.png"):
		var logo_tex := TextureRect.new()
		logo_tex.texture = load("res://assets/logo_header.png") as Texture2D
		logo_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		logo_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		logo_box.add_child(logo_tex)
	else:
		var wing_art := WingedLogoArt.new()
		wing_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		logo_box.add_child(wing_art)
		var title := UiTheme.label("3D LUDO", 38, Color(1.0, 0.90, 0.24), 10)
		title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.82))
		title.add_theme_constant_override("shadow_offset_y", 4)
		logo_box.add_child(title)

	var ribbon := ToonKit.title_plate("PILIH MAP LUDO", 18)
	ribbon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	logo_stack.add_child(ribbon)

	# Kanan: GearButton + RankButton + Pill VP & PTS
	var right_pills := HBoxContainer.new()
	right_pills.add_theme_constant_override("separation", 6)
	right_pills.alignment = BoxContainer.ALIGNMENT_END
	right_pills.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	header.add_child(right_pills)

	var gear_btn := ToonKit.ToonIconBtn.new("gear", 46.0, ToonStyle.PANEL_BLUE)
	gear_btn.pressed.connect(_toggle_settings)
	right_pills.add_child(gear_btn)

	var rank_btn := ToonKit.ToonIconBtn.new("trophy", 46.0, ToonStyle.PANEL_BLUE)
	rank_btn.pressed.connect(func(): rank_requested.emit())
	right_pills.add_child(rank_btn)

	right_pills.add_child(_currency_pill("coin", PlayerProfile.vp_total()))
	right_pills.add_child(_currency_pill("gem", PlayerProfile.rank_points()))

	var exit_hdr_btn: Button = ToonKit.btn("EXIT", "red", 13, Vector2(64, 42))
	exit_hdr_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	exit_hdr_btn.pressed.connect(_open_exit_modal)
	right_pills.add_child(exit_hdr_btn)

	# 2. CAROUSEL KARTU MAP CHAMFERED NEON
	var car_row := HBoxContainer.new()
	car_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	car_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	car_row.add_theme_constant_override("separation", 8)
	root.add_child(car_row)

	var prev_btn := CyberArrowBtn.new(-1, NEON)
	prev_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prev_btn.pressed.connect(func(): _select_board_by_index(_selected_idx - 1, true))
	car_row.add_child(prev_btn)
	_btn_prev = prev_btn

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 6
	car_row.add_child(_scroll)

	_track = HBoxContainer.new()
	_track.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_track.add_theme_constant_override("separation", int(CARD_GAP))
	_track.alignment = BoxContainer.ALIGNMENT_CENTER
	_scroll.add_child(_track)

	var next_btn := CyberArrowBtn.new(1, NEON)
	next_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_btn.pressed.connect(func(): _select_board_by_index(_selected_idx + 1, true))
	car_row.add_child(next_btn)
	_btn_next = next_btn

	# 3. BOTTOM CYBER DOCK BAR
	var dock := PanelContainer.new()
	var d_sb: StyleBoxFlat = _neon_box(Color(0.03, 0.06, 0.14, 0.88), 14, Color(NEON.r, NEON.g, NEON.b, 0.45), 2, 0.25)
	d_sb.content_margin_left = 18; d_sb.content_margin_right = 18
	d_sb.content_margin_top = 6; d_sb.content_margin_bottom = 6
	dock.add_theme_stylebox_override("panel", d_sb)
	root.add_child(dock)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 14)
	dock.add_child(foot)

	var sort_row := HBoxContainer.new()
	sort_row.add_theme_constant_override("separation", 6)
	sort_row.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_child(sort_row)
	_sort_btns.clear()
	for sm in [
		["dynamic", "DINAMIS"],
		["recent", "TERAKHIR"],
		["popular", "POPULER"],
	]:
		var sb_btn := Button.new()
		sb_btn.focus_mode = Control.FOCUS_NONE
		sb_btn.text = String(sm[1])
		sb_btn.add_theme_font_size_override("font_size", 11)
		sb_btn.custom_minimum_size = Vector2(0, 26)
		var mode_cap: String = String(sm[0])
		sb_btn.pressed.connect(func(): _set_sort_mode(mode_cap))
		sort_row.add_child(sb_btn)
		_sort_btns[mode_cap] = sb_btn
	_refresh_sort_btns()

	var sp_l := Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp_l)

	_dots_box = HBoxContainer.new()
	_dots_box.add_theme_constant_override("separation", 6)
	_dots_box.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_child(_dots_box)

	var sp_r := Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp_r)

	_hint_lbl = UiTheme.label("Geser kartu atau ketuk map untuk mulai bermain Ludo 3D!", 13, Color(0.46, 0.88, 1.0), 3)
	foot.add_child(_hint_lbl)

	# 4. Panel Pengaturan Ringkas (toggle lewat GearButton)
	_build_settings_popover()

func _build_settings_popover() -> void:
	_settings_layer = Control.new()
	_settings_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_layer.visible = false
	add_child(_settings_layer)

	var bg_dim := ColorRect.new()
	bg_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_dim.color = Color(0.01, 0.03, 0.10, 0.72)
	bg_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	bg_dim.gui_input.connect(func(ev: InputEvent):
		var mb := ev as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_settings_layer.visible = false
	)
	_settings_layer.add_child(bg_dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_layer.add_child(center)

	var pop := PanelContainer.new()
	pop.custom_minimum_size = Vector2(470, 0)
	pop.mouse_filter = Control.MOUSE_FILTER_STOP
	pop.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_BLUE, 28, ToonStyle.GOLD, 5, 7, 12), 22.0, 18.0, 22.0, 20.0))
	center.add_child(pop)
	_settings_panel = pop

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 11)
	pop.add_child(vb)

	# Header pop-up
	var hdr := HBoxContainer.new()
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr.add_theme_constant_override("separation", 10)
	vb.add_child(hdr)

	var title_pill := ToonKit.ToonPill.new("PENGATURAN & BAHASA", ToonStyle.GOLD, ToonStyle.INK_BLUE, 15)
	hdr.add_child(title_pill)

	var hdr_sp := Control.new()
	hdr_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hdr_sp)

	var x_btn: Button = ToonKit.btn("X", "red", 14, Vector2(38, 36))
	x_btn.pressed.connect(func(): _settings_layer.visible = false)
	hdr.add_child(x_btn)

	# Kartu info akun
	var acct_box := PanelContainer.new()
	acct_box.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_DEEP, 16, ToonStyle.PANEL_LIGHT, 2, 4, 3), 12.0, 8.0, 12.0, 8.0))
	vb.add_child(acct_box)

	_settings_acct_lbl = UiTheme.label("Mode: Tamu", 13, Color(0.92, 0.96, 1.0), 2)
	_settings_acct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_settings_acct_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	acct_box.add_child(_settings_acct_lbl)

	# Pemilihan Bahasa (8 bahasa dalam grid 4x2 tombol 3D ToonKit)
	var lang_hdr := UiTheme.label("PILIH BAHASA", 12, Color(1.0, 0.90, 0.36), 3)
	lang_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(lang_hdr)

	var lang_grid := GridContainer.new()
	lang_grid.columns = 4
	lang_grid.add_theme_constant_override("h_separation", 8)
	lang_grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(lang_grid)

	_lang_btns.clear()
	var lang_specs: Array = [
		["id", "ID · Indo"],
		["en", "EN · Eng"],
		["ms", "MS · Malay"],
		["es", "ES · Esp"],
		["pt", "PT · Port"],
		["fr", "FR · Fran"],
		["de", "DE · Deu"],
		["vi", "VI · Viet"],
	]
	for ls in lang_specs:
		var code: String = String(ls[0])
		var lb_btn := Button.new()
		lb_btn.text = String(ls[1])
		lb_btn.focus_mode = Control.FOCUS_NONE
		lb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lb_btn.custom_minimum_size = Vector2(0, 40)
		lb_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		lb_btn.pressed.connect(func():
			Loc.set_lang(code)
			_apply_language()
		)
		lang_grid.add_child(lb_btn)
		_lang_btns[code] = lb_btn

	# Audio (Musik & SFX)
	var audio_hdr := UiTheme.label("AUDIO & MUSIK", 12, Color(1.0, 0.90, 0.36), 3)
	audio_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(audio_hdr)

	var audio_row := HBoxContainer.new()
	audio_row.add_theme_constant_override("separation", 10)
	vb.add_child(audio_row)

	_bgm_btn = ToonKit.btn("MUSIK : ON", "green", 14, Vector2(0, 44))
	_bgm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bgm_btn.pressed.connect(func():
		var sfx: Node = get_node_or_null("/root/Sfx")
		if sfx != null and sfx.has_method("toggle_bgm_mute_auto"):
			sfx.call("toggle_bgm_mute_auto")
		_refresh_audio_btns()
	)
	audio_row.add_child(_bgm_btn)

	_sfx_btn = ToonKit.btn("SFX : ON", "green", 14, Vector2(0, 44))
	_sfx_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sfx_btn.pressed.connect(func():
		var sfx: Node = get_node_or_null("/root/Sfx")
		if sfx != null and sfx.has_method("toggle_sfx_mute"):
			sfx.call("toggle_sfx_mute")
		_refresh_audio_btns()
	)
	audio_row.add_child(_sfx_btn)

	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 8)
	vb.add_child(vol_row)

	var vol_lbl := UiTheme.label("VOL MUSIK", 11, Color(0.86, 0.94, 1.0), 2)
	vol_lbl.custom_minimum_size = Vector2(72, 0)
	vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vol_row.add_child(vol_lbl)

	var vol_dn: Button = ToonKit.btn("-", "blue", 14, Vector2(36, 34))
	vol_dn.pressed.connect(func():
		var sfx: Node = get_node_or_null("/root/Sfx")
		if sfx != null and sfx.has_method("get_bgm_volume") and sfx.has_method("set_bgm_volume"):
			sfx.call("set_bgm_volume", float(sfx.call("get_bgm_volume")) - 0.10)
		_refresh_audio_btns()
	)
	vol_row.add_child(vol_dn)

	_bgm_vol_slider = HSlider.new()
	_bgm_vol_slider.min_value = 0.0
	_bgm_vol_slider.max_value = 100.0
	_bgm_vol_slider.step = 5.0
	_bgm_vol_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bgm_vol_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bgm_vol_slider.focus_mode = Control.FOCUS_NONE
	_bgm_vol_slider.value_changed.connect(func(v: float):
		if _syncing_bgm_vol:
			return
		var sfx: Node = get_node_or_null("/root/Sfx")
		if sfx != null and sfx.has_method("set_bgm_volume"):
			sfx.call("set_bgm_volume", v / 100.0)
		if _bgm_vol_lbl != null:
			_bgm_vol_lbl.text = "%d%%" % int(round(v))
		var bgm_off2: bool = bool(sfx.get("bgm_muted")) if (sfx != null and "bgm_muted" in sfx) else false
		if _bgm_btn != null:
			_bgm_btn.text = "MUSIK : OFF" if bgm_off2 else "MUSIK : ON"
			ToonStyle.style_button(_bgm_btn, ToonStyle.kind_color("red" if bgm_off2 else "green"), 14, 18)
	)
	vol_row.add_child(_bgm_vol_slider)

	var vol_up: Button = ToonKit.btn("+", "blue", 14, Vector2(36, 34))
	vol_up.pressed.connect(func():
		var sfx: Node = get_node_or_null("/root/Sfx")
		if sfx != null and sfx.has_method("get_bgm_volume") and sfx.has_method("set_bgm_volume"):
			sfx.call("set_bgm_volume", float(sfx.call("get_bgm_volume")) + 0.10)
		_refresh_audio_btns()
	)
	vol_row.add_child(vol_up)

	_bgm_vol_lbl = UiTheme.label("45%", 12, Color(1.0, 0.90, 0.36), 2)
	_bgm_vol_lbl.custom_minimum_size = Vector2(40, 0)
	_bgm_vol_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vol_row.add_child(_bgm_vol_lbl)

	_bgm_track_btn = ToonKit.btn("LAGU : Bawaan", "blue", 13, Vector2(0, 42))
	_bgm_track_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bgm_track_btn.pressed.connect(func():
		var sfx: Node = get_node_or_null("/root/Sfx")
		if sfx != null and sfx.has_method("cycle_bgm"):
			var res: Dictionary = sfx.call("cycle_bgm") as Dictionary
			if bool(res.get("downloading", false)) and _bgm_track_btn != null:
				_bgm_track_btn.text = "UNDUH: %s..." % String(res.get("title", "BGM"))
				return
		_refresh_audio_btns()
	)
	vb.add_child(_bgm_track_btn)

	# Aksi Profil & Ganti Akun
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 10)
	vb.add_child(act_row)

	var prof_b: Button = ToonKit.btn("BUKA PROFIL", "blue", 14, Vector2(0, 44))
	prof_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prof_b.pressed.connect(func():
		_settings_layer.visible = false
		profile_requested.emit()
	)
	act_row.add_child(prof_b)

	var out_b: Button = ToonKit.btn("GANTI AKUN", "orange", 14, Vector2(0, 44))
	out_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out_b.pressed.connect(func():
		_settings_layer.visible = false
		var ga: Node = get_node_or_null("/root/GoogleAuth")
		if ga != null and ga.has_method("sign_out"):
			ga.call("sign_out", true)
	)
	act_row.add_child(out_b)

	# Baris bawah: KELUAR GAME (EXIT) & TUTUP
	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 10)
	vb.add_child(bot_row)

	var exit_b: Button = ToonKit.btn("KELUAR GAME", "red", 14, Vector2(0, 46))
	exit_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exit_b.pressed.connect(func():
		_settings_layer.visible = false
		_open_exit_modal()
	)
	bot_row.add_child(exit_b)

	var close_b: Button = ToonKit.btn("TUTUP", "slate", 14, Vector2(0, 46))
	close_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_b.pressed.connect(func(): _settings_layer.visible = false)
	bot_row.add_child(close_b)

	_refresh_settings_acct()
	_refresh_lang_btns()
	_refresh_audio_btns()

func _refresh_lang_btns() -> void:
	var cur: String = Loc.get_lang()
	for k in _lang_btns.keys():
		var b: Button = _lang_btns[k] as Button
		if b != null:
			ToonKit.style_tab(b, ToonStyle.kind_color("gold"), String(k) == cur, 12)

func _refresh_settings_acct() -> void:
	if _settings_acct_lbl == null:
		return
	var ga: Node = get_node_or_null("/root/GoogleAuth")
	if ga != null and ga.has_method("is_linked") and bool(ga.call("is_linked")):
		_settings_acct_lbl.text = "Google: %s" % String(ga.email_masked)
	else:
		_settings_acct_lbl.text = "Akun Tamu · Tautkan Google di Profil agar progres aman lintas HP."

func _apply_language() -> void:
	_boards = _load_all_boards()
	_rebuild_cards()
	_select_board_by_index(_find_board_idx(_selected_board), false)
	Loc.translate_tree(self)
	_refresh_lang_btns()

func _refresh_audio_btns() -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	var bgm_off: bool = bool(sfx.get("bgm_muted")) if (sfx != null and "bgm_muted" in sfx) else false
	var sfx_off: bool = bool(sfx.get("muted")) if (sfx != null and "muted" in sfx) else false
	if _bgm_btn != null:
		_bgm_btn.text = "MUSIK : OFF" if bgm_off else "MUSIK : ON"
		ToonStyle.style_button(_bgm_btn, ToonStyle.kind_color("red" if bgm_off else "green"), 14, 18)
	if _sfx_btn != null:
		_sfx_btn.text = "SFX : OFF" if sfx_off else "SFX : ON"
		ToonStyle.style_button(_sfx_btn, ToonStyle.kind_color("red" if sfx_off else "green"), 14, 18)
	var cur_vol: float = float(sfx.call("get_bgm_volume")) if (sfx != null and sfx.has_method("get_bgm_volume")) else 0.45
	var vol_pct: int = int(round(cur_vol * 100.0))
	if _bgm_vol_slider != null:
		_syncing_bgm_vol = true
		_bgm_vol_slider.value = float(vol_pct)
		_syncing_bgm_vol = false
	if _bgm_vol_lbl != null:
		_bgm_vol_lbl.text = "%d%%" % vol_pct
	if _bgm_track_btn != null and sfx != null and sfx.has_method("get_active_bgm_title"):
		var t_nm: String = String(sfx.call("get_active_bgm_title"))
		var total_bgm: int = (sfx.call("list_available_bgms") as Array).size() if sfx.has_method("list_available_bgms") else 1
		_bgm_track_btn.text = "LAGU : %s (%d)" % [t_nm.substr(0, 18), total_bgm]

func _toggle_settings() -> void:
	if _settings_layer != null:
		_refresh_settings_acct()
		_refresh_lang_btns()
		_refresh_audio_btns()
		_settings_layer.visible = not _settings_layer.visible
		if _settings_layer.visible and _settings_panel != null:
			ToonKit.animate_pop_in(_settings_panel)

func _open_exit_modal() -> void:
	if _exit_modal != null and is_instance_valid(_exit_modal):
		_exit_modal.queue_free()
		_exit_modal = null

	var is_id: bool = Loc.get_lang() in ["id", "ms"]
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.03, 0.10, 0.76)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	_exit_modal = dim

	var close_fn := func():
		if _exit_modal != null and is_instance_valid(_exit_modal):
			_exit_modal.queue_free()
			_exit_modal = null

	dim.gui_input.connect(func(ev: InputEvent):
		var mb := ev as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			close_fn.call()
	)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(400, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_BLUE, 28, ToonStyle.GOLD, 5, 7, 12), 24.0, 20.0, 24.0, 22.0))
	center.add_child(panel)
	ToonKit.animate_pop_in(panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var pill := ToonKit.ToonPill.new("KELUAR GAME" if is_id else "EXIT GAME", ToonStyle.GOLD, ToonStyle.INK_BLUE, 15)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(pill)

	var msg_l := UiTheme.label(
		"Yakin ingin keluar dari 3D Ludo?" if is_id else "Are you sure you want to exit 3D Ludo?",
		16, Color(1.0, 1.0, 1.0), 4
	)
	msg_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(msg_l)

	var web_hint := UiTheme.label("", 12, Color(1.0, 0.90, 0.42), 2)
	web_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	web_hint.visible = false
	vb.add_child(web_hint)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	var cancel_b: Button = ToonKit.btn("BATAL" if is_id else "CANCEL", "blue", 15, Vector2(0, 48))
	cancel_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_b.pressed.connect(close_fn)
	btn_row.add_child(cancel_b)

	var quit_b: Button = ToonKit.btn("YA, KELUAR" if is_id else "YES, EXIT", "red", 15, Vector2(0, 48))
	quit_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quit_b.pressed.connect(func():
		if OS.has_feature("web"):
			JavaScriptBridge.eval("window.close()")
			web_hint.text = "Silakan tutup tab browser ini untuk keluar dari permainan." if is_id else "Please close this browser tab to exit the game."
			web_hint.visible = true
		else:
			get_tree().quit()
	)
	btn_row.add_child(quit_b)


# ---------------------------------------------------------------- CAROUSEL KARTU MAP
func _rebuild_cards() -> void:
	if _track == null:
		return
	for ch in _track.get_children():
		ch.queue_free()
	_cards.clear()
	for i in range(_boards.size()):
		var entry: Dictionary = _make_map_card(_boards[i] as Dictionary, i)
		_cards.append(entry)
		_track.add_child(entry["card"])

	if _dots_box != null:
		for ch in _dots_box.get_children():
			ch.queue_free()
		_dots.clear()
		for i in range(_boards.size()):
			var dot := Button.new()
			dot.focus_mode = Control.FOCUS_NONE
			dot.custom_minimum_size = Vector2(14, 10)
			var i_cap: int = i
			dot.pressed.connect(func(): _select_board_by_index(i_cap, true))
			_dots_box.add_child(dot)
			_dots.append(dot)
	_refresh_carousel()

func _make_map_card(bd: Dictionary, idx: int) -> Dictionary:
	var bid: String = String(bd.get("id", ""))
	var accent: Color = bd.get("accent", NEON) as Color
	var li: Dictionary = bd.get("lock", {}) as Dictionary
	var unlocked: bool = bool(li.get("unlocked", true))

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(CARD_W, CARD_H)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	card.add_theme_stylebox_override("panel", _neon_box(Color(0.03, 0.06, 0.14), 18, Color(accent.r, accent.g, accent.b, 0.60), 2, 0.25))

	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_child(layer)

	# Artwork full-bleed memenuhi seluruh kartu
	var p_tex := TextureRect.new()
	p_tex.texture = LudoCatalog.get_thumb_texture(bid)
	p_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	p_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(p_tex)

	# Overlay chamfered neon + vignette bawah (1:1 ModePosterArt)
	var art := MapPosterArt.new(accent, unlocked)
	layer.add_child(art)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 14)
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(margin)

	var ov := VBoxContainer.new()
	ov.add_theme_constant_override("separation", 5)
	ov.mouse_filter = Control.MOUSE_FILTER_PASS
	margin.add_child(ov)

	# Badge kategori atas gelap bergaya cyber
	var top_badge := UiTheme.pill(String(bd.get("category", "PAPAN 3D")), Color(0.04, 0.08, 0.16, 0.88), accent.lightened(0.38))
	top_badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	top_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(top_badge)

	# Lencana dinamis (TERAKHIR / POPULER) di bawah badge kategori agar tidak pernah terpotong
	if unlocked:
		if bid == _last_map_id:
			var rec_pill := UiTheme.pill("★ TERAKHIR DIMAINKAN", Color(0.05, 0.30, 0.24, 0.94), Color(0.45, 1.0, 0.78))
			rec_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			rec_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ov.add_child(rec_pill)
		elif _popular_ids.has(bid):
			var pop_pill := UiTheme.pill("▲ POPULER", Color(0.36, 0.18, 0.03, 0.94), Color(1.0, 0.84, 0.32))
			pop_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			pop_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ov.add_child(pop_pill)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(spacer)

	var title_l := UiTheme.label(String(bd.get("title", bid)).to_upper(), 24, Color(1, 1, 1), 8)
	title_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	title_l.add_theme_constant_override("shadow_offset_y", 3)
	title_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(title_l)

	var sub_l := UiTheme.label(String(bd.get("subtitle", "")), 13, Color(0.90, 0.95, 1.0), 4)
	sub_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_l.custom_minimum_size = Vector2(0, 32)
	sub_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(sub_l)

	# Badge aturan papan (100% ikon + angka, bebas bahasa global) + tombol ⓘ legenda aturan
	var brules: Dictionary = bd.get("rules", {}) as Dictionary
	var raw_bonus_six: bool = bool(brules.get("bonus_on_six", true))
	var bonus_six: bool = true
	var max_six: int = 2 if (not raw_bonus_six) else int(brules.get("max_six_chain", 3))
	var bonus_cap: bool = true
	var has_blockade: bool = bool(brules.get("blockade", false))

	var rule_row := HBoxContainer.new()
	rule_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rule_row.add_theme_constant_override("separation", 5)
	rule_row.mouse_filter = Control.MOUSE_FILTER_PASS
	ov.add_child(rule_row)

	var six_txt: String = "6x0"
	var six_bg: Color = Color(0.32, 0.08, 0.12, 0.92)
	var six_fg: Color = Color(1.0, 0.64, 0.68)
	if bonus_six:
		if max_six == 2:
			six_txt = "6x2"
			six_bg = Color(0.30, 0.19, 0.04, 0.92)
			six_fg = Color(1.0, 0.86, 0.36)
		elif max_six >= 3:
			six_txt = "6x%d" % max_six
			six_bg = Color(0.05, 0.24, 0.16, 0.92)
			six_fg = Color(0.45, 1.0, 0.72)
		else:
			six_txt = "6xINF"
			six_bg = Color(0.05, 0.24, 0.16, 0.92)
			six_fg = Color(0.45, 1.0, 0.72)
	rule_row.add_child(_make_rule_pill(ICON_RULE_DICE, six_txt, six_bg, six_fg, 16, 11))

	var cap_txt: String = "+1" if bonus_cap else "+0"
	var cap_bg: Color = Color(0.06, 0.22, 0.42, 0.94) if bonus_cap else Color(0.32, 0.10, 0.14, 0.94)
	var cap_fg: Color = Color(0.70, 0.95, 1.0) if bonus_cap else Color(1.0, 0.72, 0.72)
	rule_row.add_child(_make_rule_pill(ICON_RULE_CAPTURE, cap_txt, cap_bg, cap_fg, 16, 11))

	if has_blockade:
		rule_row.add_child(_make_rule_pill(ICON_RULE_SHIELD, "x2", Color(0.24, 0.12, 0.44, 0.94), Color(0.92, 0.80, 1.0), 16, 11))

	var rank_bonus: int = LudoCatalog.get_board_rank_bonus(bid)
	if rank_bonus > 0:
		var rp_pill: Control = UiTheme.pill("+%d PTS" % rank_bonus, Color(0.28, 0.18, 0.02, 0.95), Color(1.0, 0.88, 0.28))
		rp_pill.add_theme_font_size_override("font_size", 11)
		rp_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rule_row.add_child(rp_pill)

	var info_btn: Button = ToonKit.btn("i", "blue", 12, Vector2(28, 26))
	var bd_cap: Dictionary = bd
	info_btn.pressed.connect(func(): _open_rules_modal(bd_cap))
	rule_row.add_child(info_btn)

	# Tombol HexBulletButton menyala sesuai warna signature kartu
	var cta_txt: String = Loc.t("ludo.play", "MAIN ▶")
	var cta_bg: Color = accent.darkened(0.14)
	var cta_rim: Color = accent.lightened(0.48)
	var cta_fs: int = 20
	if not unlocked:
		if bool(li.get("can_buy", false)):
			cta_txt = Loc.f("ludo.unlock_vp", [int(li.get("cost_vp", 0))], "BUKA (%d VP)")
			cta_bg = Color(0.62, 0.44, 0.08)
			cta_rim = Color(1.0, 0.88, 0.36)
			cta_fs = 16
		else:
			cta_txt = Loc.t("ludo.locked", "TERKUNCI")
			cta_bg = Color(0.12, 0.15, 0.24)
			cta_rim = Color(0.42, 0.48, 0.62)
			cta_fs = 16

	var cta_btn := HexBulletButton.new(cta_txt, cta_bg, cta_fs, Vector2(232, 50), cta_rim)
	cta_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cta_btn.pressed.connect(func():
		_select_board_by_index(idx, true)
		_activate_board(bd)
	)
	ov.add_child(cta_btn)

	# Tap pada kartu: jika belum dipilih -> fokuskan; jika sudah dipilih -> langsung masuk!
	layer.gui_input.connect(func(ev: InputEvent):
		var mb := ev as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if _selected_idx == idx:
				_activate_board(bd)
			else:
				_select_board_by_index(idx, true)
	)

	return {
		"id": bid,
		"card": card,
		"art": art,
		"cta": cta_btn,
		"accent": accent,
		"unlocked": unlocked,
		"data": bd,
	}

func _activate_board(bd: Dictionary) -> void:
	var bid: String = String(bd.get("id", ""))
	var li: Dictionary = LudoCatalog.get_lock_info(bid)
	if not bool(li.get("unlocked", true)):
		var utype: String = String(li.get("unlock_type", ""))
		var can_buy: bool = bool(li.get("can_buy", false))
		var buy_id: String = String(li.get("buy_id", ""))
		var rc: Node = get_node_or_null("/root/RankingClient")
		if utype == "hybrid" and can_buy:
			var cost_vp: int = int(li.get("cost_vp", 0))
			if rc != null and rc.has_method("spend_vp_for_board"):
				var res: Dictionary = rc.call("spend_vp_for_board", bid, cost_vp) as Dictionary
				if bool(res.get("ok", false)):
					PlayerProfile.unlock_board(bid)
					refresh_profile_badge()
					_boards = _load_all_boards()
					_rebuild_cards()
					_select_board_by_index(_find_board_idx(bid), false)
					if _hint_lbl != null:
						_hint_lbl.text = Loc.f("ludo.unlocked_ok", [LudoCatalog.get_board_title(bid)], "🎉 %s berhasil dibuka! Ketuk MAIN untuk bertanding.")
				else:
					if _hint_lbl != null:
						_hint_lbl.text = Loc.f("ludo.free_at_level", [int(li.get("min_level", 1)), PlayerProfile.level(), String(res.get("msg", ""))], "Gratis di Lv.%d (sekarang Lv.%d) · %s")
			else:
				if _hint_lbl != null:
					_hint_lbl.text = String(li.get("hint", Loc.t("ludo.locked_default", "Papan ini masih terkunci.")))
			return
		if can_buy and buy_id != "" and rc != null and rc.has_method("buy_cosmetic"):
			rc.call("buy_cosmetic", buy_id)
			if _hint_lbl != null:
				_hint_lbl.text = Loc.f("ludo.opening_dlc", [LudoCatalog.get_board_title(bid)], "Membuka papan DLC %s...")
		else:
			if _hint_lbl != null:
				_hint_lbl.text = String(li.get("hint", Loc.t("ludo.locked_default", "Papan ini masih terkunci.")))
		return
	_selected_board = bid
	_record_map_played(bid)
	map_selected.emit(bid)

func _select_board_by_index(idx: int, animate: bool) -> void:
	if _cards.is_empty():
		return
	_selected_idx = clampi(idx, 0, _cards.size() - 1)
	_selected_board = String((_cards[_selected_idx] as Dictionary).get("id", LudoCatalog.DEFAULT_BOARD_ID))
	_update_lobby_bg(_selected_board, animate)
	_refresh_carousel()
	if _scroll != null:
		var vis_w: float = _scroll.size.x if _scroll.size.x > 100.0 else 1080.0
		var step: float = CARD_W + CARD_GAP
		var target_x: float = maxf(0.0, float(_selected_idx) * step + CARD_W * 0.5 - vis_w * 0.5)
		if _scroll_tween != null and _scroll_tween.is_valid():
			_scroll_tween.kill()
		if animate:
			_scroll_tween = create_tween()
			_scroll_tween.tween_property(_scroll, "scroll_horizontal", int(target_x), 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			_scroll.scroll_horizontal = int(target_x)

func _refresh_carousel() -> void:
	for i in range(_cards.size()):
		var entry: Dictionary = _cards[i] as Dictionary
		var card: PanelContainer = entry["card"] as PanelContainer
		var art: MapPosterArt = entry["art"] as MapPosterArt
		var acc: Color = entry["accent"] as Color
		var unlocked: bool = bool(entry["unlocked"])
		var sel: bool = (i == _selected_idx)
		art.is_selected = sel
		art.queue_redraw()
		var sb: StyleBoxFlat = _neon_box(Color(0.03, 0.06, 0.14), 18, acc.lightened(0.35) if sel else Color(acc.r, acc.g, acc.b, 0.55), 3 if sel else 2, 0.72 if sel else 0.22)
		if sel:
			sb.shadow_size = 8
		card.add_theme_stylebox_override("panel", sb)
		var cta: Button = entry.get("cta", null)
		if cta != null and unlocked and cta.has_method("set_palette"):
			cta.call("set_palette", acc.darkened(0.08) if sel else acc.darkened(0.28), acc.lightened(0.50) if sel else acc.lightened(0.22), sel)
	if _btn_prev != null and _btn_prev.has_method("set_active"):
		_btn_prev.call("set_active", _selected_idx > 0)
	if _btn_next != null and _btn_next.has_method("set_active"):
		_btn_next.call("set_active", _selected_idx < _cards.size() - 1)
	for i in range(_dots.size()):
		var dot: Button = _dots[i] as Button
		var sel: bool = (i == _selected_idx)
		dot.custom_minimum_size = Vector2(36 if sel else 12, 10)
		var dsb := StyleBoxFlat.new()
		dsb.bg_color = UiTheme.COL_GOLD if sel else Color(0.55, 0.66, 0.86, 0.35)
		dsb.set_corner_radius_all(5)
		dot.add_theme_stylebox_override("normal", dsb)
		dot.add_theme_stylebox_override("hover", dsb)
		dot.add_theme_stylebox_override("pressed", dsb)

func _resolve_board_bg_tex(bid: String) -> Texture2D:
	if _bg_tex_cache.has(bid):
		return _bg_tex_cache[bid] as Texture2D
	var tex: Texture2D = null
	var bg_path: String = "res://assets/ludo/bg_%s.jpg" % bid
	if ResourceLoader.exists(bg_path):
		tex = load(bg_path) as Texture2D
	if tex == null:
		tex = LudoCatalog.get_thumb_texture(bid)
	if tex == null and ResourceLoader.exists("res://assets/submenu_bg.jpg"):
		tex = load("res://assets/submenu_bg.jpg") as Texture2D
	if tex != null:
		_bg_tex_cache[bid] = tex
	return tex

func _process(delta: float) -> void:
	if not is_visible_in_tree() or _bg_tex == null:
		return
	_bg_acc_t += delta
	if _bg_acc_t < 0.042:
		return
	var dt: float = _bg_acc_t
	_bg_acc_t = 0.0
	_bg_kb_t += dt
	var breath: float = 1.055 + 0.024 * sin(_bg_kb_t * 0.28)
	var target_px: float = clampf(float(_selected_idx - 3) * -4.5, -18.0, 18.0)
	_bg_parallax_x = lerpf(_bg_parallax_x, target_px, minf(1.0, dt * 3.2))
	var drift_x: float = sin(_bg_kb_t * 0.19) * 8.0 + _bg_parallax_x
	var drift_y: float = cos(_bg_kb_t * 0.15) * 5.0
	for tr in [_bg_tex, _bg_next_tex]:
		if tr != null:
			var tnode: TextureRect = tr as TextureRect
			if tnode == _bg_next_tex and tnode.modulate.a <= 0.001:
				continue
			tnode.pivot_offset = tnode.size * 0.5
			tnode.scale = Vector2(breath, breath)
			tnode.position = Vector2(drift_x, drift_y)

func _update_lobby_bg(bid: String, animate: bool) -> void:
	if _bg_atmo != null and _bg_atmo.has_method("set_board_theme"):
		_bg_atmo.call("set_board_theme", bid)
	if _bg_tex == null or bid == "" or bid == _bg_current_id:
		return
	var target_tex: Texture2D = _resolve_board_bg_tex(bid)
	if target_tex == null:
		return
	_bg_current_id = bid
	if _bg_tween != null and _bg_tween.is_valid():
		_bg_tween.kill()
	if not animate or _bg_next_tex == null or _bg_tex.texture == null:
		_bg_tex.texture = target_tex
		if _bg_next_tex != null:
			_bg_next_tex.modulate.a = 0.0
		return
	_bg_next_tex.texture = target_tex
	_bg_next_tex.modulate.a = 0.0
	_bg_tween = create_tween()
	_bg_tween.tween_property(_bg_next_tex, "modulate:a", 1.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_bg_tween.finished.connect(func():
		if is_inside_tree() and _bg_tex != null and _bg_next_tex != null:
			_bg_tex.texture = target_tex
			_bg_next_tex.modulate.a = 0.0
	)

func _open_daily_reward_modal() -> void:
	if _daily_modal != null and is_instance_valid(_daily_modal):
		_daily_modal.queue_free()
		_daily_modal = null

	var st: Dictionary = PlayerProfile.daily_status()
	var can_claim: bool = bool(st.get("can_claim", false))
	var day_idx: int = int(st.get("day_index", 0))
	var claimed_cnt: int = int(st.get("claimed_count", 0))

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.04, 0.14, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.z_index = 60
	add_child(dim)
	_daily_modal = dim

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)

	var panel := ToonKit.ToonPanel.new("LOGIN BONUS 7 HARI")
	panel.custom_minimum_size = Vector2(720, 0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cc.add_child(panel)

	var vb: VBoxContainer = panel.body
	vb.add_theme_constant_override("separation", 12)

	var sub := UiTheme.label("Masuk tiap hari untuk klaim VP gratis & bonus Dadu Cyber Neon di Hari ke-7!", 14, ToonStyle.TEXT_SOFT, 2)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(sub)

	var row1 := HBoxContainer.new()
	row1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_theme_constant_override("separation", 10)
	vb.add_child(row1)

	var row2 := HBoxContainer.new()
	row2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_theme_constant_override("separation", 10)
	vb.add_child(row2)

	for i in range(7):
		var vp_val: int = int(PlayerProfile.DAILY_REWARDS[i])
		var is_done: bool = (i < claimed_cnt) if not can_claim else (i < (claimed_cnt % 7))
		var is_today: bool = (can_claim and i == day_idx)
		var is_d7: bool = (i == 6)

		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.size_flags_stretch_ratio = 2.0 if is_d7 else 1.0
		cell.custom_minimum_size = Vector2(0, 108)

		var bg_c: Color = Color(0.24, 0.16, 0.04, 0.96) if is_d7 else (ToonStyle.PANEL_LIGHT if is_today else (Color(0.06, 0.24, 0.26, 0.95) if is_done else ToonStyle.PANEL_DEEP))
		var bd_c: Color = ToonStyle.kind_color("green") if is_done else (ToonStyle.GOLD if (is_today or is_d7) else Color(0.32, 0.60, 0.98, 0.70))
		var bw: int = 3 if (is_today or is_done or is_d7) else 2
		var sb := ToonStyle.with_margins(ToonStyle.sbox(bg_c, 16, bd_c, bw, bw + 3, 4 if (is_today or is_d7) else 0), 10.0, 10.0, 10.0, 10.0)
		cell.add_theme_stylebox_override("panel", sb)
		if i < 4:
			row1.add_child(cell)
		else:
			row2.add_child(cell)

		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 5)
		cell.add_child(cv)

		var day_lbl := UiTheme.label("HARI %d" % (i + 1), 13, Color(1.0, 0.96, 0.82) if is_d7 else Color(0.84, 0.94, 1.0), 3)
		day_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(day_lbl)

		var vp_lbl := UiTheme.label("+%d VP" % vp_val, 21 if is_d7 else 19, ToonStyle.GOLD, 5)
		vp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cv.add_child(vp_lbl)

		if is_d7:
			var d7_lbl := UiTheme.label("+ BONUS DADU CYBER NEON", 11, Color(0.45, 0.98, 1.0), 3)
			d7_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cv.add_child(d7_lbl)

		var pill_txt: String = "DIKLAIM" if is_done else ("HARI INI" if is_today else "TERKUNCI")
		var pill_bg: Color = ToonStyle.kind_color("green") if is_done else (ToonStyle.GOLD if is_today else Color(0.10, 0.24, 0.56, 0.95))
		var pill_fg: Color = ToonStyle.contrast_text(pill_bg) if is_today else (Color(1, 1, 1) if is_done else Color(0.72, 0.84, 1.0))
		var st_pill := ToonKit.ToonPill.new(pill_txt, pill_bg, pill_fg, 11)
		st_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cv.add_child(st_pill)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	vb.add_child(btn_row)

	var claim_txt: String = ("KLAIM +%d VP >>" % int(st["today_vp"])) if can_claim else "SUDAH DIKLAIM HARI INI"
	var claim_b := ToonKit.btn(claim_txt, "gold" if can_claim else "slate", 19 if can_claim else 16, Vector2(300, 56))
	claim_b.disabled = not can_claim
	claim_b.pressed.connect(func():
		var res: Dictionary = PlayerProfile.claim_daily_reward()
		if bool(res.get("ok", false)):
			var add_vp: int = int(res.get("vp", 0))
			var rc: Node = get_node_or_null("/root/RankingClient")
			if rc != null:
				if "vp_total" in rc:
					rc.vp_total = int(rc.vp_total) + add_vp
				if bool(res.get("bonus_dice", false)) and "owned_cosmetics" in rc and rc.owned_cosmetics is Array:
					if not rc.owned_cosmetics.has("dice_cyber_neon"):
						rc.owned_cosmetics.append("dice_cyber_neon")
				if rc.has_method("_save_local"):
					rc.call("_save_local")
			if _daily_btn != null:
				_daily_btn.badge_count = 0
				_daily_btn.queue_redraw()
			if has_method("_refresh_profile_header"):
				call("_refresh_profile_header")
			_open_daily_reward_modal()
	)
	btn_row.add_child(claim_b)

	var close_b := ToonKit.btn("TUTUP", "blue", 18, Vector2(160, 56))
	close_b.pressed.connect(func():
		if _daily_modal != null and is_instance_valid(_daily_modal):
			_daily_modal.queue_free()
			_daily_modal = null
	)
	btn_row.add_child(close_b)

# ---------------------------------------------------------------- POPUP LEGENDA ATURAN ARENA (INFO)
func _open_rules_modal(bd: Dictionary) -> void:
	if _rules_modal != null and is_instance_valid(_rules_modal):
		_rules_modal.queue_free()
		_rules_modal = null

	var rules: Dictionary = bd.get("rules", {}) as Dictionary
	var raw_bonus_six: bool = bool(rules.get("bonus_on_six", true))
	var bonus_six: bool = true
	var max_six: int = 2 if (not raw_bonus_six) else int(rules.get("max_six_chain", 3))
	var bonus_cap: bool = true
	var has_blockade: bool = bool(rules.get("blockade", false))
	var btitle: String = String(bd.get("title", "3D LUDO")).to_upper()
	var is_id: bool = Loc.get_lang() in ["id", "ms"]

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.03, 0.10, 0.74)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	_rules_modal = dim

	var close_fn := func():
		if _rules_modal != null and is_instance_valid(_rules_modal):
			_rules_modal.queue_free()
			_rules_modal = null

	dim.gui_input.connect(func(ev: InputEvent):
		var mb := ev as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			close_fn.call()
	)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(450, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_BLUE, 28, ToonStyle.GOLD, 5, 7, 12), 20.0, 18.0, 20.0, 20.0))
	center.add_child(panel)
	ToonKit.animate_pop_in(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr.add_theme_constant_override("separation", 10)
	vb.add_child(hdr)

	var title_pill := ToonKit.ToonPill.new(btitle, ToonStyle.GOLD, ToonStyle.INK_BLUE, 15)
	hdr.add_child(title_pill)

	var hsp := Control.new()
	hsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(hsp)

	var xbtn: Button = ToonKit.btn("X", "red", 14, Vector2(38, 36))
	xbtn.pressed.connect(close_fn)
	hdr.add_child(xbtn)

	var six_badge: String = "6x0"
	var six_desc: String = "Angka 6 tidak memberi lemparan tambahan." if is_id else "Rolling 6 gives no extra turn."
	var six_bg: Color = ToonStyle.kind_color("red")
	var six_fg: Color = Color(1.0, 1.0, 1.0)
	if bonus_six:
		if max_six == 2:
			six_badge = "6x2"
			six_desc = "Bonus lempar maks 1x (6 kedua tidak menambah giliran)." if is_id else "Bonus roll once (2nd consecutive 6 ends bonus)."
			six_bg = ToonStyle.GOLD
			six_fg = ToonStyle.INK_BLUE
		elif max_six >= 3:
			six_badge = "6x%d" % max_six
			six_desc = ("Dadu 6 dapat bonus lempar (6 ke-%d berturut hangus)." % max_six) if is_id else ("Rolling 6 grants extra roll (%dth in a row forfeits turn)." % max_six)
			six_bg = ToonStyle.kind_color("green")
		else:
			six_badge = "6xINF"
			six_desc = "Dadu 6 selalu memberi bonus lempar." if is_id else "Rolling 6 always grants an extra roll."
			six_bg = ToonStyle.kind_color("green")

	var rows: Array = [
		[ICON_RULE_DICE, six_badge, six_bg, six_fg, six_desc],
		[
			ICON_RULE_CAPTURE,
			"+1" if bonus_cap else "+0",
			ToonStyle.kind_color("blue") if bonus_cap else ToonStyle.kind_color("red"),
			Color(1.0, 1.0, 1.0),
			("Makan pion lawan memberi bonus lempar dadu (+1)." if bonus_cap else "Pion lawan tetap bisa dimakan, tanpa bonus lempar.") if is_id else ("Capturing an opponent pawn grants +1 bonus roll." if bonus_cap else "Opponents can still be captured, with no bonus roll."),
		],
		[
			ICON_RULE_SHIELD,
			"x2",
			ToonStyle.kind_color("orange") if has_blockade else ToonStyle.kind_color("slate"),
			Color(1.0, 1.0, 1.0),
			("Aktif: 2 pion senada memblok petak dari lawan." if has_blockade else "Nonaktif di arena ini.") if is_id else ("Active: 2 friendly pawns block opponents from landing." if has_blockade else "Inactive on this arena."),
		],
		[
			ICON_RULE_STAR,
			"AMAN" if is_id else "SAFE",
			ToonStyle.GOLD,
			ToonStyle.INK_BLUE,
			"Petak bintang aman dari makan pion lawan." if is_id else "Star tiles are safe from opponent captures.",
		],
	]

	for r in rows:
		var row_card := PanelContainer.new()
		row_card.add_theme_stylebox_override("panel", ToonStyle.with_margins(
			ToonStyle.sbox(ToonStyle.PANEL_DEEP, 14, ToonStyle.PANEL_LIGHT, 2, 3, 2), 10.0, 7.0, 10.0, 8.0))
		vb.add_child(row_card)

		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 10)
		row_card.add_child(h)

		var bp := _make_rule_pill(String(r[0]), String(r[1]), r[2] as Color, r[3] as Color, 20, 12)
		bp.custom_minimum_size = Vector2(88, 32)
		h.add_child(bp)

		var dl := UiTheme.label(String(r[4]), 13, Color(0.95, 0.98, 1.0), 2)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(dl)

	var ok_b: Button = ToonKit.btn("MENGERTI" if is_id else "GOT IT", "blue", 15, Vector2(0, 44))
	ok_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok_b.pressed.connect(close_fn)
	vb.add_child(ok_b)

func _make_rule_pill(icon_path: String, txt: String, bg: Color, fg: Color, icon_sz: int = 16, fs: int = 11) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(bg, 12, bg.lightened(0.35), 2, 3, 2), 7.0, 2.0, 8.0, 3.0))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 4)
	pc.add_child(hb)
	if ResourceLoader.exists(icon_path):
		var ico := TextureRect.new()
		ico.texture = load(icon_path) as Texture2D
		ico.custom_minimum_size = Vector2(icon_sz, icon_sz)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(ico)
	var lb := UiTheme.label(txt, fs, fg, 3)
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(lb)
	return pc
