extends Control
# LoginGate.gd — Layar masuk cerah & ramah 3D Ludo (Google Sign-In berikon 4 warna atau Mode Tamu).
# Hanya muncul sekali saat belum ada sesi tersimpan (atau setelah pemain memilih Keluar di Profil).

signal login_completed

var _google_btn: Button = null
var _google_lbl: Label = null
var _guest_btn: Button = null
var _status_lbl: Label = null


# Ikon "G" Google 4 warna (Biru, Merah, Kuning, Hijau) digambar vektor tajam di semua DPI
class GoogleGIcon extends Control:
	func _init(sz: float = 30.0) -> void:
		custom_minimum_size = Vector2(sz, sz)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var r: float = minf(size.x, size.y) * 0.38
		var w: float = maxf(3.5, minf(size.x, size.y) * 0.19)
		# Merah (atas-kiri ke atas-kanan)
		draw_arc(c, r, deg_to_rad(215.0), deg_to_rad(322.0), 28, Color(0.918, 0.263, 0.208), w, true)
		# Kuning (kiri-bawah ke kiri-atas)
		draw_arc(c, r, deg_to_rad(145.0), deg_to_rad(220.0), 20, Color(0.984, 0.737, 0.020), w, true)
		# Hijau (bawah)
		draw_arc(c, r, deg_to_rad(42.0), deg_to_rad(150.0), 28, Color(0.204, 0.659, 0.325), w, true)
		# Biru (kanan-bawah)
		draw_arc(c, r, deg_to_rad(-8.0), deg_to_rad(46.0), 20, Color(0.259, 0.522, 0.957), w, true)
		# Palang horizontal biru "G"
		var bar_h: float = w * 0.96
		draw_rect(Rect2(c.x - w * 0.05, c.y - bar_h * 0.5, r + w * 0.46, bar_h), Color(0.259, 0.522, 0.957), true)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	var ga: Node = get_node_or_null("/root/GoogleAuth")
	if ga != null:
		if ga.has_signal("sign_in_finished"):
			ga.connect("sign_in_finished", Callable(self, "_on_google_sign_in_finished"))
		if ga.has_signal("state_changed"):
			ga.connect("state_changed", Callable(self, "_refresh_ui"))
	_refresh_ui()

func _exit_tree() -> void:
	var ga: Node = get_node_or_null("/root/GoogleAuth")
	if ga != null:
		var cb_fin := Callable(self, "_on_google_sign_in_finished")
		if ga.has_signal("sign_in_finished") and ga.is_connected("sign_in_finished", cb_fin):
			ga.disconnect("sign_in_finished", cb_fin)
		var cb_st := Callable(self, "_refresh_ui")
		if ga.has_signal("state_changed") and ga.is_connected("state_changed", cb_st):
			ga.disconnect("state_changed", cb_st)

func _load_login_bg() -> Texture2D:
	for p in [
		"res://assets/ludo/bg_login.jpg",
		"res://assets/ludo/bg_sky_island.jpg",
		"res://assets/ludo/bg_candy_lollipop.jpg",
		"res://assets/ludo/bg_candi_nusantara.jpg",
	]:
		if ResourceLoader.exists(p):
			var r: Resource = ResourceLoader.load(p)
			if r is Texture2D:
				return r as Texture2D
	return null

func _load_brand_logo() -> Texture2D:
	for p in ["res://assets/logo_startup.png", "res://assets/icon_512.png"]:
		if ResourceLoader.exists(p):
			var r: Resource = ResourceLoader.load(p)
			if r is Texture2D:
				return r as Texture2D
	return null

func _build_ui() -> void:
	# Latar langit cerah cadangan bila gambar belum termuat
	var sky_base := ColorRect.new()
	sky_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky_base.color = Color(0.24, 0.66, 0.98, 1.0)
	sky_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sky_base)

	# Background gambar 3D Ludo yang cerah & penuh warna
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.texture = _load_login_bg()
	add_child(bg)

	# Lapisan cahaya terang lembut (TIDAK gelap) agar teks & kartu tetap kontras
	var soft_wash := ColorRect.new()
	soft_wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	soft_wash.color = Color(1.0, 0.99, 0.96, 0.14)
	soft_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(soft_wash)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# Kartu utama besar, cerah, bersih & ramah
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(620, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.99, 0.995, 1.0, 0.94)
	sb.border_color = Color(1.0, 0.78, 0.18, 0.96)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(28)
	sb.content_margin_left = 44
	sb.content_margin_right = 44
	sb.content_margin_top = 28
	sb.content_margin_bottom = 30
	sb.shadow_color = Color(0.06, 0.22, 0.48, 0.28)
	sb.shadow_size = 24
	sb.shadow_offset = Vector2(0, 8)
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	# Logo 3D LUDO di bagian atas kartu
	var logo_tex: Texture2D = _load_brand_logo()
	if logo_tex != null:
		var logo := TextureRect.new()
		logo.texture = logo_tex
		logo.custom_minimum_size = Vector2(230, 148)
		logo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(logo)
	else:
		var title := Label.new()
		title.text = "3D LUDO"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 46)
		title.add_theme_color_override("font_color", Color(0.08, 0.34, 0.76))
		vbox.add_child(title)

	# Pill sapaan cerah
	var pill_wrap := CenterContainer.new()
	vbox.add_child(pill_wrap)
	var pill := PanelContainer.new()
	var pill_sb := StyleBoxFlat.new()
	pill_sb.bg_color = Color(0.90, 0.96, 1.0, 1.0)
	pill_sb.border_color = Color(0.24, 0.66, 0.98, 0.65)
	pill_sb.set_border_width_all(1)
	pill_sb.set_corner_radius_all(999)
	pill_sb.content_margin_left = 18
	pill_sb.content_margin_right = 18
	pill_sb.content_margin_top = 5
	pill_sb.content_margin_bottom = 5
	pill.add_theme_stylebox_override("panel", pill_sb)
	pill_wrap.add_child(pill)

	var badge := Label.new()
	badge.text = "★  SELAMAT DATANG DI 3D LUDO  ★"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 14)
	badge.add_theme_color_override("font_color", Color(0.09, 0.42, 0.82))
	pill.add_child(badge)

	var sub := Label.new()
	sub.text = "Masuk sekali saja — progres, koleksi dadu & peringkatmu tersimpan aman!"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Color(0.22, 0.32, 0.46))
	vbox.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 4)
	vbox.add_child(spacer)

	# Tombol BESAR Masuk dengan Google + Ikon Google 4 warna
	_google_btn = _make_google_btn()
	_google_btn.pressed.connect(_on_google_pressed)
	vbox.add_child(_google_btn)

	# Tombol BESAR Main sebagai Tamu (biru langit cerah)
	_guest_btn = _make_guest_btn("MAIN SEBAGAI TAMU")
	_guest_btn.pressed.connect(_on_guest_pressed)
	vbox.add_child(_guest_btn)

	_status_lbl = Label.new()
	_status_lbl.text = ""
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_font_size_override("font_size", 14)
	_status_lbl.add_theme_color_override("font_color", Color(0.14, 0.45, 0.78))
	vbox.add_child(_status_lbl)

	var hint := Label.new()
	hint.text = "Akun Tamu bisa langsung bermain dan ditautkan ke Google kapan saja lewat menu Profil tanpa kehilangan progres."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.40, 0.50, 0.64))
	vbox.add_child(hint)

func _make_google_btn() -> Button:
	var btn := Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(0, 68)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(1.0, 1.0, 1.0, 1.0)
	normal.border_color = Color(0.76, 0.83, 0.91, 1.0)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(18)
	normal.shadow_color = Color(0.08, 0.24, 0.48, 0.14)
	normal.shadow_size = 8
	normal.shadow_offset = Vector2(0, 3)
	btn.add_theme_stylebox_override("normal", normal)

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.95, 0.98, 1.0, 1.0)
	hover.border_color = Color(0.26, 0.52, 0.96, 0.90)
	btn.add_theme_stylebox_override("hover", hover)

	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.90, 0.94, 0.99, 1.0)
	btn.add_theme_stylebox_override("pressed", pressed)

	var dis: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	dis.bg_color = Color(0.94, 0.96, 0.98, 0.85)
	dis.border_color = Color(0.82, 0.86, 0.90, 0.80)
	btn.add_theme_stylebox_override("disabled", dis)

	# Isi tombol: Ikon Google 4 warna + Teks besar rata tengah
	var inner_center := CenterContainer.new()
	inner_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(inner_center)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner_center.add_child(row)

	var g_icon := GoogleGIcon.new(32.0)
	row.add_child(g_icon)

	_google_lbl = Label.new()
	_google_lbl.text = "Masuk dengan Google"
	_google_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_google_lbl.add_theme_font_size_override("font_size", 21)
	_google_lbl.add_theme_color_override("font_color", Color(0.12, 0.18, 0.28))
	row.add_child(_google_lbl)

	return btn

func _make_guest_btn(label_text: String) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0, 62)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 19)
	btn.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 1.0))
	btn.add_theme_color_override("font_disabled_color", Color(1.0, 1.0, 1.0, 0.65))

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.10, 0.56, 0.96, 1.0)
	normal.border_color = Color(0.06, 0.44, 0.82, 1.0)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(18)
	normal.shadow_color = Color(0.08, 0.42, 0.86, 0.28)
	normal.shadow_size = 10
	normal.shadow_offset = Vector2(0, 4)
	btn.add_theme_stylebox_override("normal", normal)

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.16, 0.63, 1.0, 1.0)
	btn.add_theme_stylebox_override("hover", hover)

	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.07, 0.46, 0.84, 1.0)
	btn.add_theme_stylebox_override("pressed", pressed)

	var dis: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	dis.bg_color = Color(0.45, 0.72, 0.95, 0.65)
	dis.border_color = Color(0.40, 0.65, 0.88, 0.50)
	btn.add_theme_stylebox_override("disabled", dis)
	return btn

func _refresh_ui() -> void:
	if _google_btn == null or _guest_btn == null or _status_lbl == null:
		return
	var ga: Node = get_node_or_null("/root/GoogleAuth")
	if ga == null:
		_google_btn.disabled = true
		_status_lbl.text = "Mode Tamu siap dimainkan."
		return
	var busy: bool = bool(ga.call("is_busy"))
	var has_plugin: bool = bool(ga.call("plugin_available"))
	_guest_btn.disabled = busy
	if not has_plugin:
		_google_btn.disabled = true
		if _google_lbl != null:
			_google_lbl.text = "Masuk dengan Google (Play Store)"
			_google_lbl.add_theme_color_override("font_color", Color(0.42, 0.48, 0.56))
		if _status_lbl.text == "":
			_status_lbl.text = "Login Google aktif di versi Android Play Store. Kamu bisa langsung bermain sebagai Tamu."
			_status_lbl.add_theme_color_override("font_color", Color(0.16, 0.46, 0.76))
	elif busy:
		_google_btn.disabled = true
		if _google_lbl != null:
			_google_lbl.text = "Menghubungkan Google..."
			_google_lbl.add_theme_color_override("font_color", Color(0.24, 0.36, 0.54))
		_status_lbl.text = "Membuka pilihan akun Google di perangkat..."
		_status_lbl.add_theme_color_override("font_color", Color(0.82, 0.50, 0.04))
	else:
		_google_btn.disabled = false
		if _google_lbl != null:
			_google_lbl.text = "Masuk dengan Google"
			_google_lbl.add_theme_color_override("font_color", Color(0.12, 0.18, 0.28))

func _on_google_pressed() -> void:
	var ga: Node = get_node_or_null("/root/GoogleAuth")
	if ga == null:
		return
	if _status_lbl != null:
		_status_lbl.text = "Menghubungi server login..."
		_status_lbl.add_theme_color_override("font_color", Color(0.82, 0.50, 0.04))
	ga.call("sign_in")
	_refresh_ui()

func _on_guest_pressed() -> void:
	var ga: Node = get_node_or_null("/root/GoogleAuth")
	if ga != null and ga.has_method("continue_as_guest"):
		ga.call("continue_as_guest")
	login_completed.emit()

func _on_google_sign_in_finished(ok: bool, message: String) -> void:
	_refresh_ui()
	if ok:
		if _status_lbl != null:
			_status_lbl.text = message
			_status_lbl.add_theme_color_override("font_color", Color(0.08, 0.58, 0.32))
		login_completed.emit()
	else:
		if _status_lbl != null:
			_status_lbl.text = message
			_status_lbl.add_theme_color_override("font_color", Color(0.82, 0.20, 0.20))
