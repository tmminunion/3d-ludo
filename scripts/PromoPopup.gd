extends Control
# PromoPopup.gd — Popup Promo / Event di Lobi Utama 3D Ludo.
# Data live dari 3D Ludo Studio → server DLC paket `config_promo` (kind "config", meta_json.promos[]).
# Tiap promo: { id, version, title, tag, desc, image_url, cta_label, action, action_param,
#               accent, start_unix, end_unix, priority, frequency, auto_popup, active }
# Gambar hero (PNG transparan / WebP / JPG) diunduh & di-cache ke user://promos/.

const UiTheme = preload("res://scripts/UiTheme.gd")
const ToonKit = preload("res://scripts/ToonKit.gd")
const ToonStyle = preload("res://scripts/ToonStyle.gd")

signal action_requested(action: String, param: String)
signal closed

const PROMO_PKG_ID: String = "config_promo"
const SEEN_PATH: String = "user://promo_seen.cfg"
const CACHE_DIR: String = "user://promos"
const SESSION_META: String = "promo_session_seen"
const STAGE_W: float = 860.0
const STAGE_H: float = 460.0
const HERO_W: float = 440.0
const HERO_H: float = 500.0

var _promos: Array = []
var _idx: int = 0
var _closing: bool = false
var _t: float = 0.0

var _dim: ColorRect = null
var _stage: Control = null
var _card: PanelContainer = null
var _rays: PromoRays = null
var _hero: TextureRect = null
var _hero_base_y: float = 0.0
var _tag_pill: ToonKit.ToonPill = null
var _title_l: Label = null
var _desc_l: Label = null
var _timer_l: Label = null
var _cta_btn: Button = null
var _dots_box: HBoxContainer = null
var _prev_btn: Button = null
var _next_btn: Button = null
var _skip_chk: CheckBox = null


# =========================================================================
# DATA HELPER (static) — dibaca dari DlcManager.get_item_meta("config_promo")
# =========================================================================
static func _dlc() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null("DlcManager")


static func _now_unix() -> int:
	var dlc: Node = _dlc()
	if dlc != null and dlc.has_method("_now_server_unix"):
		return int(dlc.call("_now_server_unix"))
	return int(Time.get_unix_time_from_system())


static func load_promos() -> Array:
	var dlc: Node = _dlc()
	if dlc == null or not dlc.has_method("get_item_meta"):
		return []
	var meta: Dictionary = dlc.call("get_item_meta", PROMO_PKG_ID) as Dictionary
	var raw: Variant = meta.get("promos", [])
	if not (raw is Array):
		return []
	var now: int = _now_unix()
	var out: Array = []
	for it in (raw as Array):
		if not (it is Dictionary):
			continue
		var p: Dictionary = it as Dictionary
		if String(p.get("id", "")).strip_edges() == "":
			continue
		var act_v: Variant = p.get("active", true)
		if (act_v is bool and not act_v) or (not (act_v is bool) and int(act_v) == 0):
			continue
		var st: int = int(p.get("start_unix", 0))
		var en: int = int(p.get("end_unix", 0))
		if st > 0 and now < st:
			continue
		if en > 0 and now > en:
			continue
		out.append(p)
	out.sort_custom(func(a, b): return int((a as Dictionary).get("priority", 0)) > int((b as Dictionary).get("priority", 0)))
	return out


static func _seen_key(p: Dictionary) -> String:
	return "%s_v%d" % [String(p.get("id", "")), int(p.get("version", 1))]


static func pick_auto_promos() -> Array:
	var cfg := ConfigFile.new()
	cfg.load(SEEN_PATH)
	var today: String = Time.get_date_string_from_system()
	var sess: Dictionary = Engine.get_meta(SESSION_META, {}) as Dictionary
	var out: Array = []
	for p_v in load_promos():
		var p: Dictionary = p_v as Dictionary
		var ap_v: Variant = p.get("auto_popup", true)
		if (ap_v is bool and not ap_v) or (not (ap_v is bool) and int(ap_v) == 0):
			continue
		var key: String = _seen_key(p)
		if String(cfg.get_value("skip_day", key, "")) == today:
			continue
		var freq: String = String(p.get("frequency", "daily")).to_lower()
		if freq == "once" and cfg.has_section_key("seen", key):
			continue
		if freq == "daily" and String(cfg.get_value("daily", key, "")) == today:
			continue
		if freq == "session" and sess.has(key):
			continue
		out.append(p)
	return out


static func mark_seen(p: Dictionary) -> void:
	var key: String = _seen_key(p)
	var cfg := ConfigFile.new()
	cfg.load(SEEN_PATH)
	cfg.set_value("seen", key, true)
	cfg.set_value("daily", key, Time.get_date_string_from_system())
	cfg.save(SEEN_PATH)
	var sess: Dictionary = Engine.get_meta(SESSION_META, {}) as Dictionary
	sess[key] = true
	Engine.set_meta(SESSION_META, sess)


static func mark_skip_today(p: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SEEN_PATH)
	cfg.set_value("skip_day", _seen_key(p), Time.get_date_string_from_system())
	cfg.save(SEEN_PATH)


static func _parse_color(raw: String, fallback: Color) -> Color:
	var s: String = raw.strip_edges()
	if s == "":
		return fallback
	if not s.begins_with("#"):
		s = "#" + s
	if Color.html_is_valid(s):
		return Color.html(s)
	return fallback


# =========================================================================
# LIFECYCLE
# =========================================================================
func setup(promos: Array, start_idx: int = 0) -> void:
	_promos = promos.duplicate(true)
	_idx = clampi(start_idx, 0, maxi(0, _promos.size() - 1))
	if is_inside_tree():
		_show_current()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 70
	_build_ui()
	get_viewport().size_changed.connect(_fit_stage)
	_fit_stage()
	_show_current()
	# Animasi muncul: dim fade + stage pop
	modulate.a = 0.0
	_stage.scale = _stage.scale * 0.82
	var target_scale: Vector2 = _stage_fit_scale()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 1.0, 0.22)
	tw.tween_property(_stage, "scale", target_scale, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_t += delta
	if _hero != null:
		_hero.position.y = _hero_base_y + sin(_t * 1.8) * 8.0
		_hero.rotation = sin(_t * 0.9) * 0.018
	if _timer_l != null and int(_t * 2.0) != int((_t - delta) * 2.0):
		_refresh_timer()


func _stage_fit_scale() -> Vector2:
	var vp: Vector2 = get_viewport_rect().size
	var s: float = minf(1.0, minf((vp.x - 24.0) / STAGE_W, (vp.y - 24.0) / (STAGE_H + 40.0)))
	return Vector2(s, s)


func _fit_stage() -> void:
	if _stage == null:
		return
	_stage.pivot_offset = Vector2(STAGE_W, STAGE_H) * 0.5
	_stage.scale = _stage_fit_scale()


# =========================================================================
# UI
# =========================================================================
func _build_ui() -> void:
	_dim = ColorRect.new()
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(0.01, 0.03, 0.12, 0.80)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)

	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_CENTER)
	_stage.offset_left = -STAGE_W * 0.5
	_stage.offset_right = STAGE_W * 0.5
	_stage.offset_top = -STAGE_H * 0.5 + 20.0
	_stage.offset_bottom = STAGE_H * 0.5 + 20.0
	_stage.custom_minimum_size = Vector2(STAGE_W, STAGE_H)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)

	# --- Kartu utama
	_card = PanelContainer.new()
	_card.position = Vector2(0, 40)
	_card.size = Vector2(STAGE_W, STAGE_H - 40.0)
	_card.custom_minimum_size = _card.size
	_stage.add_child(_card)

	var deco := PromoCardDeco.new()
	deco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	deco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(deco)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_right", int(HERO_W) - 30)
	margin.add_theme_constant_override("margin_bottom", 22)
	_card.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	_tag_pill = ToonKit.ToonPill.new("EVENT SPESIAL", ToonStyle.GOLD, Color(0.12, 0.06, 0.0), 13)
	_tag_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	vb.add_child(_tag_pill)

	_title_l = UiTheme.label("PROMO", 34, Color(1, 1, 1), 7)
	_title_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_l.custom_minimum_size = Vector2(360, 0)
	vb.add_child(_title_l)

	_desc_l = UiTheme.label("", 15, ToonStyle.TEXT_SOFT, 3)
	_desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_l.custom_minimum_size = Vector2(360, 0)
	_desc_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_desc_l)

	_timer_l = UiTheme.label("", 14, Color(1.0, 0.86, 0.40), 3)
	vb.add_child(_timer_l)

	var cta_row := HBoxContainer.new()
	cta_row.add_theme_constant_override("separation", 12)
	vb.add_child(cta_row)

	_cta_btn = ToonKit.btn("LIHAT SEKARANG »", "gold", 20, Vector2(250, 58))
	_cta_btn.pressed.connect(_on_cta)
	cta_row.add_child(_cta_btn)

	var later_btn := ToonKit.btn("NANTI", "blue", 16, Vector2(110, 58))
	later_btn.pressed.connect(close_popup)
	cta_row.add_child(later_btn)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	vb.add_child(foot)

	_skip_chk = CheckBox.new()
	_skip_chk.text = "Jangan tampilkan lagi hari ini"
	_skip_chk.focus_mode = Control.FOCUS_NONE
	_skip_chk.add_theme_font_size_override("font_size", 12)
	_skip_chk.add_theme_color_override("font_color", Color(0.72, 0.84, 1.0))
	foot.add_child(_skip_chk)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(sp)

	_prev_btn = _mini_btn("◀")
	_prev_btn.pressed.connect(func(): _go(-1))
	foot.add_child(_prev_btn)
	_dots_box = HBoxContainer.new()
	_dots_box.add_theme_constant_override("separation", 6)
	_dots_box.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_child(_dots_box)
	_next_btn = _mini_btn("▶")
	_next_btn.pressed.connect(func(): _go(1))
	foot.add_child(_next_btn)

	# --- Hero PNG transparan (menyembul keluar kartu) + sinar berputar di belakangnya
	var hero_wrap := Control.new()
	hero_wrap.position = Vector2(STAGE_W - HERO_W + 10.0, STAGE_H - HERO_H - 6.0)
	hero_wrap.size = Vector2(HERO_W, HERO_H)
	hero_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(hero_wrap)

	_rays = PromoRays.new()
	_rays.position = Vector2(-60, -40)
	_rays.size = Vector2(HERO_W + 120.0, HERO_H + 40.0)
	_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hero_wrap.add_child(_rays)

	_hero = TextureRect.new()
	_hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero.size = Vector2(HERO_W, HERO_H)
	_hero.pivot_offset = Vector2(HERO_W * 0.5, HERO_H)
	_hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hero_base_y = 0.0
	hero_wrap.add_child(_hero)

	# --- Tombol tutup (X) di pojok kanan atas kartu
	var x_btn := Button.new()
	x_btn.text = "✕"
	x_btn.focus_mode = Control.FOCUS_NONE
	x_btn.custom_minimum_size = Vector2(48, 48)
	x_btn.position = Vector2(STAGE_W - 30.0, 18.0)
	x_btn.size = Vector2(48, 48)
	ToonStyle.style_button(x_btn, Color(0.86, 0.20, 0.30), 20, 24)
	x_btn.pressed.connect(close_popup)
	_stage.add_child(x_btn)


func _mini_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(38, 34)
	ToonStyle.style_button(b, Color(0.12, 0.34, 0.80), 14, 14, Color(1, 1, 1), Color(-1, -1, -1), 8.0)
	return b


func _go(dir: int) -> void:
	if _promos.size() <= 1:
		return
	_idx = posmod(_idx + dir, _promos.size())
	_show_current()


func _show_current() -> void:
	if _card == null or _promos.is_empty():
		return
	var p: Dictionary = _promos[_idx] as Dictionary
	var accent: Color = _parse_color(String(p.get("accent", "")), ToonStyle.GOLD)

	_card.add_theme_stylebox_override("panel", ToonStyle.sbox(Color(0.05, 0.12, 0.36, 0.97), 28, accent, 4, 7, 18))
	var deco: PromoCardDeco = _card.get_child(0) as PromoCardDeco
	if deco != null:
		deco.accent = accent
		deco.queue_redraw()
	if _rays != null:
		_rays.accent = accent

	var tag: String = String(p.get("tag", "")).strip_edges()
	_tag_pill.visible = tag != ""
	_tag_pill.label.text = tag.to_upper()
	_tag_pill.set_colors(accent, ToonStyle.contrast_text(accent))

	_title_l.text = String(p.get("title", "PROMO")).to_upper()
	_desc_l.text = String(p.get("desc", ""))
	var action: String = String(p.get("action", "none")).to_lower()
	var cta_txt: String = String(p.get("cta_label", "")).strip_edges()
	_cta_btn.visible = action != "none" and action != ""
	_cta_btn.text = (cta_txt if cta_txt != "" else "LIHAT SEKARANG") + " »"
	_refresh_timer()

	for ch in _dots_box.get_children():
		ch.queue_free()
	var multi: bool = _promos.size() > 1
	_prev_btn.visible = multi
	_next_btn.visible = multi
	_dots_box.visible = multi
	if multi:
		for i in range(_promos.size()):
			var d := ColorRect.new()
			d.custom_minimum_size = Vector2(22 if i == _idx else 9, 9)
			d.color = accent if i == _idx else Color(0.5, 0.64, 0.9, 0.55)
			_dots_box.add_child(d)

	mark_seen(p)
	_hero.texture = null
	_load_hero(String(p.get("image_url", "")).strip_edges(), String(p.get("id", "promo")), _idx)


func _refresh_timer() -> void:
	if _timer_l == null or _promos.is_empty():
		return
	var p: Dictionary = _promos[_idx] as Dictionary
	var en: int = int(p.get("end_unix", 0))
	if en <= 0:
		_timer_l.visible = false
		return
	var left: int = maxi(0, en - _now_unix())
	_timer_l.visible = true
	var d: int = left / 86400
	var h: int = (left % 86400) / 3600
	var m: int = (left % 3600) / 60
	var s: int = left % 60
	if d > 0:
		_timer_l.text = "⏳ BERAKHIR DALAM %dH %02dJ %02dM" % [d, h, m]
	else:
		_timer_l.text = "⏳ BERAKHIR DALAM %02d:%02d:%02d" % [h, m, s]


# =========================================================================
# HERO IMAGE (download + cache)
# =========================================================================
func _load_hero(url: String, pid: String, for_idx: int) -> void:
	if not url.begins_with("http"):
		return
	var cache_path: String = "%s/%s_%s.img" % [CACHE_DIR, pid.validate_filename(), url.md5_text().substr(0, 12)]
	if FileAccess.file_exists(cache_path):
		var cached: Texture2D = _tex_from_bytes(FileAccess.get_file_as_bytes(cache_path))
		if cached != null:
			_set_hero(cached)
			return
	var http := HTTPRequest.new()
	http.timeout = 20.0
	add_child(http)
	http.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, body: PackedByteArray):
		http.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			return
		var tex: Texture2D = _tex_from_bytes(body)
		if tex == null:
			return
		DirAccess.make_dir_recursive_absolute(CACHE_DIR)
		var f := FileAccess.open(cache_path, FileAccess.WRITE)
		if f != null:
			f.store_buffer(body)
			f.close()
		if for_idx == _idx:
			_set_hero(tex)
	)
	if http.request(url) != OK:
		http.queue_free()


func _set_hero(tex: Texture2D) -> void:
	if _hero == null:
		return
	_hero.texture = tex
	_hero.modulate.a = 0.0
	_hero.scale = Vector2(0.86, 0.86)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_hero, "modulate:a", 1.0, 0.28)
	tw.tween_property(_hero, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _tex_from_bytes(buf: PackedByteArray) -> Texture2D:
	if buf.size() < 12:
		return null
	var img := Image.new()
	var err: int = ERR_FILE_UNRECOGNIZED
	if buf[0] == 0x89 and buf[1] == 0x50:
		err = img.load_png_from_buffer(buf)
	elif buf[0] == 0xFF and buf[1] == 0xD8:
		err = img.load_jpg_from_buffer(buf)
	elif buf[0] == 0x52 and buf[1] == 0x49 and buf[8] == 0x57 and buf[9] == 0x45:
		err = img.load_webp_from_buffer(buf)
	if err != OK or img.is_empty():
		return null
	if img.get_width() > 1024 or img.get_height() > 1024:
		var k: float = 1024.0 / float(maxi(img.get_width(), img.get_height()))
		img.resize(int(img.get_width() * k), int(img.get_height() * k), Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# =========================================================================
# AKSI
# =========================================================================
func _on_cta() -> void:
	if _promos.is_empty():
		return
	var p: Dictionary = _promos[_idx] as Dictionary
	var action: String = String(p.get("action", "none")).to_lower()
	var param: String = String(p.get("action_param", "")).strip_edges()
	var am: Node = get_node_or_null("/root/AnalyticsManager")
	if am != null and am.has_method("log_event"):
		am.call("log_event", "promo_click", {"promo_id": String(p.get("id", "")), "action": action})
	_apply_skip()
	_closing = true
	visible = false
	action_requested.emit(action, param)
	closed.emit()
	if is_instance_valid(self):
		queue_free()


func _apply_skip() -> void:
	if _skip_chk != null and _skip_chk.button_pressed:
		for p_v in _promos:
			mark_skip_today(p_v as Dictionary)


func close_popup() -> void:
	if _closing:
		return
	_closing = true
	_apply_skip()
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.18)
	tw.tween_property(_stage, "scale", _stage.scale * 0.9, 0.18)
	tw.chain().tween_callback(func():
		closed.emit()
		queue_free()
	)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		close_popup()
		get_viewport().set_input_as_handled()


# =========================================================================
# DEKORASI (digambar, tanpa aset tambahan)
# =========================================================================
class PromoRays extends Control:
	var accent: Color = Color(1.0, 0.82, 0.24)
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = Vector2(size.x * 0.5, size.y * 0.52)
		var r: float = minf(size.x, size.y) * 0.62
		var n: int = 16
		for i in range(n):
			var a0: float = _t * 0.30 + TAU * float(i) / float(n)
			var a1: float = a0 + TAU / float(n * 2)
			var pts := PackedVector2Array([c, c + Vector2(cos(a0), sin(a0)) * r, c + Vector2(cos(a1), sin(a1)) * r])
			draw_colored_polygon(pts, Color(accent.r, accent.g, accent.b, 0.13))
		for k in range(7):
			var rr: float = r * (0.62 - float(k) * 0.075)
			draw_circle(c, rr, Color(accent.r, accent.g, accent.b, 0.045))
		# kilau bintang kecil berkedip
		for j in range(9):
			var ang: float = float(j) * 2.37 + 0.6
			var dist: float = r * (0.45 + 0.4 * fmod(float(j) * 0.618, 1.0))
			var p: Vector2 = c + Vector2(cos(ang), sin(ang)) * dist
			var tw: float = 0.5 + 0.5 * sin(_t * 3.0 + float(j) * 1.7)
			var sz: float = 3.0 + 5.0 * tw
			var col := Color(1, 1, 1, 0.35 + 0.55 * tw)
			draw_line(p - Vector2(sz, 0), p + Vector2(sz, 0), col, 2.0)
			draw_line(p - Vector2(0, sz), p + Vector2(0, sz), col, 2.0)


class PromoCardDeco extends Control:
	var accent: Color = Color(1.0, 0.82, 0.24)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		# pita diagonal lembut di sisi kanan (latar hero)
		var band := PackedVector2Array([Vector2(w * 0.52, 0), Vector2(w, 0), Vector2(w, h), Vector2(w * 0.40, h)])
		draw_colored_polygon(band, Color(accent.r, accent.g, accent.b, 0.10))
		var band2 := PackedVector2Array([Vector2(w * 0.60, 0), Vector2(w * 0.66, 0), Vector2(w * 0.54, h), Vector2(w * 0.48, h)])
		draw_colored_polygon(band2, Color(1, 1, 1, 0.05))
		# garis neon atas
		draw_line(Vector2(34, 12), Vector2(w * 0.45, 12), Color(accent.r, accent.g, accent.b, 0.55), 3.0)
