extends Control
# LoginGate.gd — Layar masuk pertama kali (Google Sign-In atau Mode Tamu).
# Hanya muncul sekali saat belum ada sesi tersimpan (atau setelah pemain memilih Keluar di Profil).

signal login_completed

var _google_btn: Button = null
var _guest_btn: Button = null
var _status_lbl: Label = null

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

func _build_ui() -> void:
	# Latar arena Ludo
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_path: String = "res://assets/ludo/bg_nusantara.jpg"
	if ResourceLoader.exists(bg_path):
		bg.texture = load(bg_path) as Texture2D
	add_child(bg)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.11, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(500, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.08, 0.20, 0.92)
	sb.border_color = Color(0.16, 0.86, 1.0, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(18)
	sb.content_margin_left = 34
	sb.content_margin_right = 34
	sb.content_margin_top = 30
	sb.content_margin_bottom = 28
	sb.shadow_color = Color(0.0, 0.75, 1.0, 0.22)
	sb.shadow_size = 18
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	card.add_child(vbox)

	# Badge kecil di atas judul
	var badge := Label.new()
	badge.text = "✦  SELAMAT DATANG  ✦"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 13)
	badge.add_theme_color_override("font_color", Color(1.0, 0.82, 0.22))
	vbox.add_child(badge)

	var title := Label.new()
	title.text = "3D LUDO"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	vbox.add_child(title)

	var sub := Label.new()
	sub.text = "Masuk sekali — sesi & progres otomatis tersimpan"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.68, 0.85, 1.0))
	vbox.add_child(sub)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	vbox.add_child(spacer)

	# Tombol Masuk dengan Google
	_google_btn = _make_action_btn(
		"G   MASUK DENGAN GOOGLE",
		Color(0.96, 0.98, 1.0),
		Color(0.06, 0.11, 0.22),
		Color(0.22, 0.88, 1.0, 0.95)
	)
	_google_btn.pressed.connect(_on_google_pressed)
	vbox.add_child(_google_btn)

	# Tombol Main sebagai Tamu
	_guest_btn = _make_action_btn(
		"MAIN SEBAGAI TAMU",
		Color(0.08, 0.20, 0.38, 0.95),
		Color(0.95, 0.98, 1.0),
		Color(0.24, 0.72, 0.96, 0.75)
	)
	_guest_btn.pressed.connect(_on_guest_pressed)
	vbox.add_child(_guest_btn)

	_status_lbl = Label.new()
	_status_lbl.text = ""
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_lbl.add_theme_font_size_override("font_size", 13)
	_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.28))
	vbox.add_child(_status_lbl)

	var hint := Label.new()
	hint.text = "Akun Tamu bisa langsung bermain dan ditautkan ke Google kapan saja lewat menu Profil tanpa kehilangan progres."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color(0.58, 0.74, 0.90, 0.88))
	vbox.add_child(hint)

func _make_action_btn(label_text: String, bg_col: Color, fg_col: Color, border_col: Color) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.custom_minimum_size = Vector2(0, 54)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", fg_col)
	btn.add_theme_color_override("font_hover_color", fg_col)
	btn.add_theme_color_override("font_pressed_color", fg_col)
	btn.add_theme_color_override("font_disabled_color", Color(fg_col.r, fg_col.g, fg_col.b, 0.55))

	var normal := StyleBoxFlat.new()
	normal.bg_color = bg_col
	normal.border_color = border_col
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(12)
	btn.add_theme_stylebox_override("normal", normal)

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_col.lightened(0.08)
	btn.add_theme_stylebox_override("hover", hover)

	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg_col.darkened(0.10)
	btn.add_theme_stylebox_override("pressed", pressed)

	var dis: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	dis.bg_color = Color(bg_col.r, bg_col.g, bg_col.b, 0.45)
	dis.border_color = Color(border_col.r, border_col.g, border_col.b, 0.35)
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
		_google_btn.text = "G   MASUK DENGAN GOOGLE (ANDROID AAB)"
		if _status_lbl.text == "":
			_status_lbl.text = "Login Google aktif di build Android Play Store (AAB). Kamu bisa lanjut sebagai Tamu."
			_status_lbl.add_theme_color_override("font_color", Color(0.66, 0.82, 0.96))
	elif busy:
		_google_btn.disabled = true
		_google_btn.text = "MENGHUBUNGKAN GOOGLE..."
		_status_lbl.text = "Membuka pilihan akun Google di perangkat..."
		_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.28))
	else:
		_google_btn.disabled = false
		_google_btn.text = "G   MASUK DENGAN GOOGLE"

func _on_google_pressed() -> void:
	var ga: Node = get_node_or_null("/root/GoogleAuth")
	if ga == null:
		return
	if _status_lbl != null:
		_status_lbl.text = "Menghubungi server login..."
		_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.28))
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
			_status_lbl.add_theme_color_override("font_color", Color(0.18, 0.90, 0.52))
		login_completed.emit()
	else:
		if _status_lbl != null:
			_status_lbl.text = message
			_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
