extends RefCounted
# CyberUiKit.gd — Komponen UI Neon-Cyber Bersama (Misi, Ranking, & halaman HUD lain):
# - Gfx: poligon chamfer/hexagon & ikon vektor ringan (mahkota, piala, pedang, jam, gembok, koin)
# - VectorIcon: Control ikon vektor terpadu
# - CyberActionBtn: tombol aksi cyber chamfered dengan bloom neon & sheen
# - NeonProgressBar: bar progres neon chamfered dengan flare ujung

const UiTheme = preload("res://scripts/UiTheme.gd")

const NEON: Color = Color(0.16, 0.88, 1.0)
const AQUA: Color = Color(0.14, 0.98, 0.92)
const GOLD: Color = Color(1.0, 0.80, 0.16)
const AMBER: Color = Color(1.0, 0.62, 0.10)
const SILVER: Color = Color(0.76, 0.88, 1.0)
const BRONZE: Color = Color(0.96, 0.56, 0.22)
const EMERALD: Color = Color(0.16, 0.96, 0.60)
const MAGENTA: Color = Color(0.88, 0.24, 1.0)
const CRIMSON: Color = Color(0.98, 0.28, 0.42)
const PURPLE: Color = Color(0.66, 0.36, 1.0)
const ELECTRIC_BLUE: Color = Color(0.12, 0.56, 1.0)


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
		var hw: float = r * 1.15
		var top_y: float = center.y - r * 0.78
		var mid_y: float = center.y + r * 0.04
		var bot_y: float = center.y + r * 0.66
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
		canvas.draw_colored_polygon(facet, Color(hi_col.r, hi_col.g, hi_col.b, 0.50))
		canvas.draw_line(
			Vector2(center.x - hw * 0.78, bot_y + r * 0.14),
			Vector2(center.x + hw * 0.78, bot_y + r * 0.14),
			hi_col,
			maxf(1.5, r * 0.16),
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
		canvas.draw_line(Vector2(center.x, center.y + r * 0.10), Vector2(center.x, center.y + r * 0.50), col, 2.4, true)
		canvas.draw_line(Vector2(center.x - r * 0.42, center.y + r * 0.56), Vector2(center.x + r * 0.42, center.y + r * 0.56), col.lightened(0.28), 2.6, true)

	static func draw_swords(canvas: CanvasItem, center: Vector2, r: float, col: Color) -> void:
		var s: float = r * 0.64
		canvas.draw_line(Vector2(center.x - s, center.y + s), Vector2(center.x + s, center.y - s), col.lightened(0.24), 2.2, true)
		canvas.draw_line(Vector2(center.x + s, center.y + s), Vector2(center.x - s, center.y - s), col.lightened(0.24), 2.2, true)
		canvas.draw_line(Vector2(center.x - s * 0.90, center.y + s * 0.24), Vector2(center.x - s * 0.24, center.y + s * 0.90), col, 2.0, true)
		canvas.draw_line(Vector2(center.x + s * 0.90, center.y + s * 0.24), Vector2(center.x + s * 0.24, center.y + s * 0.90), col, 2.0, true)

	static func draw_check(canvas: CanvasItem, center: Vector2, r: float, col: Color, width: float = 2.4) -> void:
		var p1: Vector2 = center + Vector2(-r * 0.66, r * 0.04)
		var p2: Vector2 = center + Vector2(-r * 0.14, r * 0.56)
		var p3: Vector2 = center + Vector2(r * 0.72, -r * 0.52)
		canvas.draw_line(p1, p2, col, width, true)
		canvas.draw_line(p2, p3, col, width, true)

	static func draw_clock(canvas: CanvasItem, center: Vector2, r: float, col: Color) -> void:
		canvas.draw_arc(center, r * 0.86, 0.0, TAU, 22, col, 1.8, true)
		canvas.draw_line(center, center + Vector2(0.0, -r * 0.50), col, 1.8, true)
		canvas.draw_line(center, center + Vector2(r * 0.40, r * 0.22), col, 1.8, true)
		canvas.draw_circle(center, 1.5, col)

	static func draw_lock(canvas: CanvasItem, center: Vector2, r: float, col: Color) -> void:
		var bw: float = r * 1.12
		var bh: float = r * 0.86
		var body_rect := Rect2(Vector2(center.x - bw * 0.5, center.y - r * 0.08), Vector2(bw, bh))
		canvas.draw_arc(
			Vector2(center.x, center.y - r * 0.14),
			r * 0.38,
			PI,
			TAU,
			14,
			col,
			1.8,
			true
		)
		canvas.draw_rect(body_rect, Color(col.r, col.g, col.b, 0.25), true)
		canvas.draw_rect(body_rect, col, false, 1.6)
		canvas.draw_circle(Vector2(center.x, center.y + r * 0.34), maxf(1.2, r * 0.14), col)

	static func draw_refresh(canvas: CanvasItem, center: Vector2, r: float, col: Color) -> void:
		var rad: float = r * 0.78
		canvas.draw_arc(center, rad, -PI * 0.82, PI * 0.72, 20, col, 2.2, true)
		var tip: Vector2 = center + Vector2(cos(-PI * 0.82), sin(-PI * 0.82)) * rad
		var head := PackedVector2Array([
			tip + Vector2(-r * 0.14, -r * 0.30),
			tip + Vector2(r * 0.34, -r * 0.04),
			tip + Vector2(-r * 0.16, r * 0.24),
		])
		canvas.draw_colored_polygon(head, col)
		var tip2: Vector2 = center + Vector2(cos(PI * 0.72), sin(PI * 0.72)) * rad
		canvas.draw_circle(tip2, 1.6, col)

	static func draw_clipboard(canvas: CanvasItem, center: Vector2, r: float, col: Color) -> void:
		var bw: float = r * 1.20
		var bh: float = r * 1.50
		var rect := Rect2(center - Vector2(bw * 0.5, bh * 0.44), Vector2(bw, bh))
		canvas.draw_rect(rect, Color(col.r, col.g, col.b, 0.18), true)
		canvas.draw_rect(rect, col, false, 1.7)
		var clip := Rect2(Vector2(center.x - bw * 0.26, rect.position.y - r * 0.16), Vector2(bw * 0.52, r * 0.30))
		canvas.draw_rect(clip, col, true)
		for i in range(3):
			var yy: float = rect.position.y + bh * (0.34 + float(i) * 0.22)
			canvas.draw_line(
				Vector2(rect.position.x + bw * 0.24, yy),
				Vector2(rect.position.x + bw * 0.78, yy),
				col,
				1.6,
				true
			)

	static func draw_double_chevron(canvas: CanvasItem, center: Vector2, r: float, dir: float, col: Color) -> void:
		var offs: Array = [-r * 0.30, r * 0.26]
		for ox in offs:
			var cx: float = center.x + float(ox)
			canvas.draw_line(Vector2(cx - dir * r * 0.28, center.y - r * 0.54), Vector2(cx + dir * r * 0.26, center.y), col, 2.5, true)
			canvas.draw_line(Vector2(cx + dir * r * 0.26, center.y), Vector2(cx - dir * r * 0.28, center.y + r * 0.54), col, 2.5, true)

	static func draw_coin_star(canvas: CanvasItem, center: Vector2, r: float) -> void:
		canvas.draw_circle(center, r * 1.15, Color(1.0, 0.78, 0.14, 0.20))
		canvas.draw_circle(center, r, Color(0.76, 0.46, 0.04, 1.0))
		canvas.draw_circle(center, r * 0.84, Color(1.0, 0.78, 0.16, 1.0))
		canvas.draw_circle(center, r * 0.70, Color(0.94, 0.64, 0.08, 1.0))
		draw_star5(canvas, center + Vector2(0.0, 0.4), r * 0.50, Color(1.0, 0.98, 0.84, 1.0))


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

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.44
		if kind == "back":
			draw_circle(c, r * 0.98, Color(accent.r, accent.g, accent.b, 0.22))
			draw_arc(c, r * 0.98, 0.0, TAU, 22, Color(accent.r, accent.g, accent.b, 0.86), 1.6, true)
			Gfx.draw_double_chevron(self, c, r * 0.62, -1.0, Color(0.96, 0.99, 1.0))
		elif kind == "refresh":
			Gfx.draw_refresh(self, c, r, accent)
		elif kind == "trophy":
			Gfx.draw_trophy(self, c, r, accent)
		elif kind == "clipboard":
			Gfx.draw_clipboard(self, c, r, accent)
		elif kind == "swords":
			Gfx.draw_swords(self, c, r, accent)
		elif kind == "clock":
			Gfx.draw_clock(self, c, r, accent)
		elif kind == "check":
			Gfx.draw_check(self, c, r, accent, 2.5)
		elif kind == "lock":
			Gfx.draw_lock(self, c, r, accent)
		elif kind == "crown":
			Gfx.draw_crown(self, c, r, accent, accent_hi)
		elif kind == "coin_star":
			Gfx.draw_coin_star(self, c, r * 0.94)
		elif kind == "hexstar":
			var hex := Gfx.hex_poly(c, r * 0.96, -30.0)
			var loop := hex.duplicate()
			loop.append(hex[0])
			draw_colored_polygon(hex, Color(accent.r, accent.g, accent.b, 0.20))
			draw_polyline(loop, accent, 1.7, true)
			Gfx.draw_star5(self, c, r * 0.48, accent.lightened(0.32))
		else:
			Gfx.draw_star5(self, c, r, accent)


class CyberActionBtn extends Button:
	var accent: Color = NEON
	var icon_kind: String = ""
	var label_text: String = ""
	var font_sz: int = 14
	var muted_mode: bool = false
	var _lbl: Label = null
	var _ico: VectorIcon = null

	func _init(
		txt: String,
		col: Color,
		ico: String = "",
		sz: Vector2 = Vector2(126, 44),
		fsize: int = 14,
		is_muted: bool = false
	) -> void:
		label_text = txt
		accent = col
		icon_kind = ico
		font_sz = fsize
		muted_mode = is_muted
		custom_minimum_size = sz
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		text = ""

		var emp := StyleBoxEmpty.new()
		add_theme_stylebox_override("normal", emp)
		add_theme_stylebox_override("hover", emp)
		add_theme_stylebox_override("pressed", emp)
		add_theme_stylebox_override("disabled", emp)
		add_theme_stylebox_override("focus", emp)

		var hb := HBoxContainer.new()
		hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 7)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hb)

		if icon_kind != "":
			var ic_col: Color = Color(0.60, 0.72, 0.86) if muted_mode else (accent.lightened(0.45) if icon_kind == "back" else Color(0.96, 0.99, 1.0))
			var ic_sz: Vector2 = Vector2(24, 24) if icon_kind == "back" else (Vector2(18, 18) if icon_kind == "refresh" else Vector2(16, 16))
			_ico = VectorIcon.new(icon_kind, ic_col, ic_sz)
			hb.add_child(_ico)

		_lbl = UiTheme.label(label_text, font_sz, Color(0.62, 0.74, 0.88) if muted_mode else Color(0.98, 0.99, 1.0), 4)
		_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(_lbl)

		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		button_down.connect(queue_redraw)
		button_up.connect(queue_redraw)

	func set_caption(txt: String) -> void:
		label_text = txt
		if _lbl != null:
			_lbl.text = txt

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 10.0 or h < 10.0:
			return
		var hov: bool = is_hovered() and not disabled
		var prs: bool = button_pressed and not disabled
		var cut: float = minf(12.0, h * 0.28)
		var poly := Gfx.chamfer_poly(w, h, cut, 2.0, 0.0)
		var loop := poly.duplicate()
		loop.append(poly[0])

		var bg: Color
		var bd: Color
		if muted_mode or disabled:
			bg = Color(0.05, 0.11, 0.24, 0.82)
			bd = Color(0.24, 0.44, 0.70, 0.56)
		else:
			var base_bg := Color(accent.r * 0.16 + 0.03, accent.g * 0.28 + 0.06, accent.b * 0.44 + 0.14, 0.94)
			bg = base_bg.lightened(0.16 if prs else (0.10 if hov else 0.0))
			bd = accent.lightened(0.25 if hov else 0.08)

		if not (muted_mode or disabled):
			draw_polyline(loop, Color(accent.r, accent.g, accent.b, 0.36 if hov else 0.22), 7.5 if hov else 5.5, true)

		draw_colored_polygon(poly, bg)

		if not (muted_mode or disabled):
			var sheen := PackedVector2Array([
				Vector2(2.0 + cut, 3.0),
				Vector2(w - 2.0 - cut, 3.0),
				Vector2(w - 4.0, h * 0.44),
				Vector2(4.0, h * 0.44),
			])
			draw_colored_polygon(sheen, Color(1.0, 1.0, 1.0, 0.12 if hov else 0.08))

		draw_polyline(loop, bd, 2.2 if not (muted_mode or disabled) else 1.5, true)

		if not (muted_mode or disabled):
			draw_line(
				Vector2(w * 0.24, h - 2.0),
				Vector2(w * 0.76, h - 2.0),
				Color(1.0, 1.0, 1.0, 0.72),
				1.6,
				true
			)


class NeonProgressBar extends Control:
	var fill_col: Color = AQUA
	var fill_end: Color = NEON
	var ratio: float = 0.0

	func _init(bar_h: float = 14.0, c_start: Color = AQUA, c_end: Color = NEON) -> void:
		fill_col = c_start
		fill_end = c_end
		custom_minimum_size = Vector2(80, bar_h)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_progress(cur: float, max_v: float) -> void:
		ratio = clampf(cur / maxf(1.0, max_v), 0.0, 1.0)
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 10.0 or h < 5.0:
			return
		var cut: float = minf(5.0, h * 0.42)
		var track := Gfx.chamfer_poly(w, h, cut, 1.0, 0.0)
		var t_loop := track.duplicate()
		t_loop.append(track[0])
		draw_colored_polygon(track, Color(0.02, 0.06, 0.16, 0.92))
		draw_polyline(t_loop, Color(fill_end.r, fill_end.g, fill_end.b, 0.46), 1.3, true)

		if ratio <= 0.005:
			return

		var fw: float = maxf(h * 0.8, (w - 4.0) * ratio)
		var fill_poly := PackedVector2Array([
			Vector2(2.0 + cut * 0.6, 2.0),
			Vector2(2.0 + fw, 2.0),
			Vector2(2.0 + fw, h - 2.0),
			Vector2(2.0 + cut * 0.6, h - 2.0),
			Vector2(2.0, h * 0.5),
		])
		draw_rect(Rect2(Vector2(2.0, 0.0), Vector2(fw, h)), Color(fill_col.r, fill_col.g, fill_col.b, 0.22), true)
		draw_colored_polygon(fill_poly, fill_col)
		draw_line(
			Vector2(4.0, 3.4),
			Vector2(maxf(5.0, fw - 1.0), 3.4),
			Color(1.0, 1.0, 1.0, 0.60),
			maxf(1.5, h * 0.17),
			true
		)
		var tip := Vector2(2.0 + fw - 1.0, h * 0.5)
		draw_circle(tip, h * 0.50, Color(fill_col.r, fill_col.g, fill_col.b, 0.40))
		draw_circle(tip, h * 0.25, Color(1.0, 1.0, 1.0, 0.92))
