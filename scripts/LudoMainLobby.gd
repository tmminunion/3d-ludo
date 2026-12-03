extends Control
# LudoMainLobby.gd — Main Lobby standalone 3D Ludo bergaya The Cup Tip.
# Menampilkan kartu untuk semua map Ludo 3D; ketuk kartu map untuk masuk ke sub-menu Pilih Pion, Dadu, Bendera & Mabar.

const LudoCatalog = preload("res://modes/ludo/LudoCatalog.gd")
const PlayerProfile = preload("res://scripts/PlayerProfile.gd")

signal map_selected(board_id: String)

var _boards: Array = []
var _selected_id: String = LudoCatalog.DEFAULT_BOARD_ID
var _bg_tex: TextureRect = null
var _cards_box: HBoxContainer = null
var _name_input: LineEdit = null

const MAP_BADGES: Dictionary = {
	"sky_island": {"tag": "KLASIK", "col": Color(0.24, 0.78, 1.0)},
	"candi_nusantara": {"tag": "NUSANTARA", "col": Color(0.96, 0.76, 0.30)},
	"rumah_adat": {"tag": "NUSANTARA", "col": Color(0.94, 0.62, 0.28)},
	"candy_lollipop": {"tag": "CANDY", "col": Color(1.0, 0.44, 0.74)},
	"copper_lab": {"tag": "STEAMPUNK", "col": Color(0.95, 0.56, 0.26)},
	"royal_gold": {"tag": "ROYAL", "col": Color(0.98, 0.82, 0.32)},
	"neon_nexus": {"tag": "CYBERPUNK", "col": Color(0.18, 0.92, 1.0)},
}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	PlayerProfile.ensure_initialized()
	_boards = LudoCatalog.list_boards()
	_build_ui()
	_rebuild_cards()
	_apply_bg(_selected_id)
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and dlc.has_signal("dlc_updated"):
		dlc.connect("dlc_updated", Callable(self, "_on_dlc_updated"))

func _on_dlc_updated() -> void:
	_boards = LudoCatalog.list_boards()
	_rebuild_cards()

func set_selected_board(bid: String) -> void:
	if bid != "":
		_selected_id = bid
		_apply_bg(_selected_id)

func _build_ui() -> void:
	# 1. Backdrop gelap berbintang dinamis
	_bg_tex = TextureRect.new()
	_bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg_tex)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.04, 0.10, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	# 2. Layout utama vertikal
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 16)
	margin.add_child(root_v)

	# --- TOP BAR (gaya The Cup Tip) ---
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 14)
	root_v.add_child(top_bar)

	var title_col := VBoxContainer.new()
	title_col.add_theme_constant_override("separation", 2)
	top_bar.add_child(title_col)

	var title_lbl := Label.new()
	title_lbl.text = "3D LUDO"
	title_lbl.add_theme_font_size_override("font_size", 34)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 1.0))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.12, 0.45, 0.92, 0.9))
	title_lbl.add_theme_constant_override("outline_size", 6)
	title_col.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "Pilih arena favoritmu — lanjut ke sub-menu untuk pilih pion, dadu & mabar"
	sub_lbl.add_theme_font_size_override("font_size", 14)
	sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.85, 0.98))
	title_col.add_child(sub_lbl)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(sp)

	# Nama pemain
	var prof_panel := PanelContainer.new()
	var p_sb := StyleBoxFlat.new()
	p_sb.bg_color = Color(0.08, 0.12, 0.24, 0.88)
	p_sb.border_color = Color(0.26, 0.72, 1.0, 0.72)
	p_sb.set_border_width_all(2)
	p_sb.set_corner_radius_all(12)
	p_sb.content_margin_left = 12
	p_sb.content_margin_right = 12
	p_sb.content_margin_top = 6
	p_sb.content_margin_bottom = 6
	prof_panel.add_theme_stylebox_override("panel", p_sb)
	top_bar.add_child(prof_panel)

	var prof_row := HBoxContainer.new()
	prof_row.add_theme_constant_override("separation", 8)
	prof_panel.add_child(prof_row)

	var pl_lbl := Label.new()
	pl_lbl.text = "PEMAIN:"
	pl_lbl.add_theme_font_size_override("font_size", 12)
	pl_lbl.add_theme_color_override("font_color", Color(0.65, 0.80, 0.98))
	prof_row.add_child(pl_lbl)

	_name_input = LineEdit.new()
	_name_input.text = PlayerProfile.player_name()
	_name_input.placeholder_text = "Nama Pemain"
	_name_input.custom_minimum_size = Vector2(150, 32)
	_name_input.max_length = 16
	_name_input.text_changed.connect(func(nt: String):
		var clean: String = nt.strip_edges()
		if clean != "":
			PlayerProfile.set_player_name(clean)
	)
	prof_row.add_child(_name_input)

	# Badge versi aplikasi
	var ver_str: String = String(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var ver_lbl := Label.new()
	ver_lbl.text = "v%s" % ver_str
	ver_lbl.add_theme_font_size_override("font_size", 13)
	ver_lbl.add_theme_color_override("font_color", Color(0.60, 0.74, 0.94))
	ver_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_bar.add_child(ver_lbl)

	# --- CAROUSEL KARTU SEMUA MAP ---
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = 12
	root_v.add_child(scroll)

	var center_v := CenterContainer.new()
	center_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center_v)

	_cards_box = HBoxContainer.new()
	_cards_box.add_theme_constant_override("separation", 18)
	center_v.add_child(_cards_box)

	# --- FOOTER ---
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	root_v.add_child(foot)

	var hint := Label.new()
	hint.text = "Geser ke kiri/kanan untuk melihat semua %d map • Ketuk kartu map untuk masuk Sub-Menu Pilih Pion" % _boards.size()
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.72, 0.82, 0.96, 0.9))
	foot.add_child(hint)

func _rebuild_cards() -> void:
	for ch in _cards_box.get_children():
		ch.queue_free()
	for b_item in _boards:
		var bd: Dictionary = b_item as Dictionary
		var card: Control = _make_map_card(bd)
		_cards_box.add_child(card)

func _make_map_card(bd: Dictionary) -> Control:
	var bid: String = String(bd.get("id", "sky_island"))
	var title: String = String(bd.get("title", bid))
	var sub: String = String(bd.get("subtitle", ""))
	var meta: Dictionary = MAP_BADGES.get(bid, {"tag": "ARENA", "col": Color(0.28, 0.82, 1.0)}) as Dictionary
	var tag_txt: String = String(meta.get("tag", "ARENA"))
	var acc: Color = meta.get("col", Color(0.28, 0.82, 1.0)) as Color

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(256, 360)
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.09, 0.20, 0.92)
	sb.border_color = acc
	sb.set_border_width_all(3 if bid == _selected_id else 2)
	sb.set_corner_radius_all(18)
	sb.shadow_color = Color(acc.r, acc.g, acc.b, 0.28)
	sb.shadow_size = 10
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)

	# Preview gambar map
	var img_wrap := PanelContainer.new()
	img_wrap.custom_minimum_size = Vector2(0, 152)
	img_wrap.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	img_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var isb := StyleBoxFlat.new()
	isb.bg_color = Color(0.05, 0.06, 0.14, 1.0)
	isb.set_corner_radius_all(12)
	img_wrap.add_theme_stylebox_override("panel", isb)
	vb.add_child(img_wrap)

	var tr := TextureRect.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_path: String = "res://assets/ludo/bg_%s.jpg" % bid
	if ResourceLoader.exists(bg_path):
		tr.texture = load(bg_path) as Texture2D
	img_wrap.add_child(tr)

	# Badge kategori
	var badge := Label.new()
	badge.text = "  %s  " % tag_txt
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	badge.add_theme_font_size_override("font_size", 11)
	badge.add_theme_color_override("font_color", Color(0.04, 0.06, 0.12))
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = acc
	bsb.set_corner_radius_all(8)
	bsb.content_margin_left = 6
	bsb.content_margin_right = 6
	bsb.content_margin_top = 2
	bsb.content_margin_bottom = 2
	badge.add_theme_stylebox_override("normal", bsb)
	vb.add_child(badge)

	# Judul map
	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.add_theme_font_size_override("font_size", 19)
	t_lbl.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(t_lbl)

	# Deskripsi singkat
	var d_lbl := Label.new()
	d_lbl.text = sub
	d_lbl.add_theme_font_size_override("font_size", 12)
	d_lbl.add_theme_color_override("font_color", Color(0.75, 0.83, 0.95))
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(d_lbl)

	# Tombol masuk sub-menu pilih pion
	var btn := Button.new()
	btn.text = "PILIH PION & MAIN »"
	btn.custom_minimum_size = Vector2(0, 42)
	btn.mouse_filter = Control.MOUSE_FILTER_PASS
	var b_norm := StyleBoxFlat.new()
	b_norm.bg_color = acc.darkened(0.18)
	b_norm.border_color = acc.lightened(0.25)
	b_norm.set_border_width_all(2)
	b_norm.set_corner_radius_all(10)
	btn.add_theme_stylebox_override("normal", b_norm)
	var b_hov := b_norm.duplicate() as StyleBoxFlat
	b_hov.bg_color = acc
	btn.add_theme_stylebox_override("hover", b_hov)
	btn.add_theme_stylebox_override("pressed", b_hov)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", Color(0.04, 0.06, 0.12))
	btn.pressed.connect(func():
		_selected_id = bid
		_apply_bg(bid)
		map_selected.emit(bid)
	)
	vb.add_child(btn)

	return panel

func _apply_bg(bid: String) -> void:
	if _bg_tex == null:
		return
	var path: String = "res://assets/ludo/bg_%s.jpg" % bid
	if ResourceLoader.exists(path):
		_bg_tex.texture = load(path) as Texture2D
