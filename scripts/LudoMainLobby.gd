extends Control
# LudoMainLobby.gd — Main Lobby standalone 3D Ludo bergaya The Cup Tip.
# Menampilkan kartu untuk semua map Ludo 3D (mapping tempat), dengan fokus kartu tengah,
# geser/snap smooth, panah kiri/kanan, dot indikator, serta Profil, Rank, dan Battle Pass.

const LudoCatalog = preload("res://modes/ludo/LudoCatalog.gd")
const PlayerProfile = preload("res://scripts/PlayerProfile.gd")
const LobbyKit = preload("res://scripts/LobbyKit.gd")

signal map_selected(board_id: String)
signal profile_requested
signal rank_requested
signal battle_pass_requested
signal shop_requested
signal season_requested

var _boards: Array = []
var _selected_id: String = LudoCatalog.DEFAULT_BOARD_ID
var _bg_tex: TextureRect = null
var _scroll: ScrollContainer = null
var _cards_box: HBoxContainer = null
var _dots_box: HBoxContainer = null
var _card_nodes: Array = []
var _profile_btn: Button = null
var _scroll_tween: Tween = null
var _dragging: bool = false
var _drag_snap_timer: float = 0.0
var _last_scroll_x: float = -1.0
var _focus_update_pending: bool = false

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
	_boards = _load_all_boards()
	_build_ui()
	_rebuild_cards()
	_apply_bg(_selected_id)
	refresh_profile_badge()
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and dlc.has_signal("dlc_updated") and not dlc.dlc_updated.is_connected(Callable(self, "_on_dlc_updated")):
		dlc.dlc_updated.connect(Callable(self, "_on_dlc_updated"))
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc != null and rc.has_signal("profile_synced") and not rc.profile_synced.is_connected(Callable(self, "refresh_profile_badge")):
		rc.profile_synced.connect(Callable(self, "refresh_profile_badge"))
	call_deferred("_focus_selected_card", false)

func _load_all_boards() -> Array:
	var out: Array = []
	for bid_v in LudoCatalog.list_board_ids():
		var bid: String = String(bid_v)
		var bd: Dictionary = LudoCatalog.load_board(bid)
		if bd.is_empty():
			bd = {"id": bid, "title": LudoCatalog.get_board_title(bid), "subtitle": LudoCatalog.get_board_subtitle(bid)}
		out.append(bd)
	return out

func _on_dlc_updated() -> void:
	_boards = _load_all_boards()
	_rebuild_cards()
	_apply_bg(_selected_id)
	call_deferred("_focus_selected_card", false)

func set_selected_board(bid: String) -> void:
	if bid != "":
		_selected_id = bid
		_apply_bg(_selected_id)
		_refresh_card_visuals()
		_refresh_dots()
		if is_inside_tree():
			call_deferred("_focus_selected_card", false)

func refresh_profile_badge() -> void:
	if _profile_btn == null:
		return
	var pname: String = PlayerProfile.player_name()
	var lv: int = PlayerProfile.level()
	var rtitle: String = PlayerProfile.rank_title()
	_profile_btn.text = "👤 %s  •  Lv.%d %s" % [pname, lv, rtitle]

func _make_top_btn(txt: String, bg: Color, border: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 44)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", Color(0.98, 0.99, 1.0))
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	b.add_theme_stylebox_override("normal", sb)
	var sh := sb.duplicate() as StyleBoxFlat
	sh.bg_color = bg.lightened(0.14)
	b.add_theme_stylebox_override("hover", sh)
	b.add_theme_stylebox_override("pressed", sh)
	return b

func _build_ui() -> void:
	# 1. Backdrop gelap berbintang dinamis sesuai map terpilih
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
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 14)
	margin.add_child(root_v)

	# --- TOP BAR (Profil, Rank, Battle Pass — gaya The Cup Tip) ---
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 10)
	root_v.add_child(top_bar)

	var title_col := VBoxContainer.new()
	title_col.add_theme_constant_override("separation", 2)
	top_bar.add_child(title_col)

	var title_lbl := Label.new()
	title_lbl.text = "3D LUDO"
	title_lbl.add_theme_font_size_override("font_size", 32)
	title_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 1.0))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.12, 0.45, 0.92, 0.9))
	title_lbl.add_theme_constant_override("outline_size", 6)
	title_col.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "Pilih mapping tempat — geser kartu map lalu pilih pion, dadu & mabar"
	sub_lbl.add_theme_font_size_override("font_size", 13)
	sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.85, 0.98))
	title_col.add_child(sub_lbl)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(sp)

	_profile_btn = _make_top_btn("👤 Profil", Color(0.08, 0.14, 0.28, 0.92), Color(0.28, 0.78, 1.0, 0.85))
	_profile_btn.pressed.connect(func(): profile_requested.emit())
	top_bar.add_child(_profile_btn)

	var rank_btn := _make_top_btn("🏆 RANK", Color(0.18, 0.14, 0.06, 0.92), Color(0.98, 0.78, 0.26, 0.90))
	rank_btn.pressed.connect(func(): rank_requested.emit())
	top_bar.add_child(rank_btn)

	var bp_btn := _make_top_btn("⭐ BATTLE PASS", Color(0.16, 0.08, 0.28, 0.92), Color(0.84, 0.42, 1.0, 0.90))
	bp_btn.pressed.connect(func(): battle_pass_requested.emit())
	top_bar.add_child(bp_btn)

	var shop_btn := _make_top_btn("🛒 SHOP", Color(0.06, 0.18, 0.22, 0.92), Color(0.20, 0.92, 0.72, 0.90))
	shop_btn.pressed.connect(func(): shop_requested.emit())
	top_bar.add_child(shop_btn)

	# --- CAROUSEL KARTU SEMUA MAP DENGAN PANAH KIRI/KANAN ---
	var carousel_row := HBoxContainer.new()
	carousel_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carousel_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	carousel_row.add_theme_constant_override("separation", 8)
	root_v.add_child(carousel_row)

	var prev_btn := LobbyKit.nav_btn("◀", Vector2(46, 86))
	prev_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prev_btn.pressed.connect(func(): _step_board(-1))
	carousel_row.add_child(prev_btn)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 10
	_scroll.gui_input.connect(_on_scroll_gui_input)
	carousel_row.add_child(_scroll)

	_cards_box = HBoxContainer.new()
	_cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_box.add_theme_constant_override("separation", 18)
	_scroll.add_child(_cards_box)

	var next_btn := LobbyKit.nav_btn("▶", Vector2(46, 86))
	next_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_btn.pressed.connect(func(): _step_board(1))
	carousel_row.add_child(next_btn)

	# --- FOOTER + DOT INDIKATOR ---
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	root_v.add_child(foot)

	var ver_str: String = String(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var hint := Label.new()
	hint.text = "Geser kiri/kanan untuk %d map • v%s" % [_boards.size(), ver_str]
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.72, 0.82, 0.96, 0.9))
	foot.add_child(hint)

	var fsp := Control.new()
	fsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(fsp)

	_dots_box = HBoxContainer.new()
	_dots_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots_box.add_theme_constant_override("separation", 7)
	foot.add_child(_dots_box)

func _on_scroll_gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging = true
				_drag_snap_timer = 0.0
				if _scroll_tween != null and _scroll_tween.is_valid():
					_scroll_tween.kill()
			else:
				_dragging = false
				_drag_snap_timer = 0.14
	elif ev is InputEventScreenTouch:
		var st := ev as InputEventScreenTouch
		if st.pressed:
			_dragging = true
			_drag_snap_timer = 0.0
			if _scroll_tween != null and _scroll_tween.is_valid():
				_scroll_tween.kill()
		else:
			_dragging = false
			_drag_snap_timer = 0.14

func _process(delta: float) -> void:
	if not is_visible_in_tree() or _scroll == null or _card_nodes.is_empty():
		return
	var cur_x: float = float(_scroll.scroll_horizontal)
	if absf(cur_x - _last_scroll_x) > 0.5:
		_last_scroll_x = cur_x
		_update_focus_from_scroll()
		if not _dragging:
			_drag_snap_timer = 0.16
	elif _drag_snap_timer > 0.0 and not _dragging:
		_drag_snap_timer -= delta
		if _drag_snap_timer <= 0.0:
			_snap_to_nearest_card()

func _update_focus_from_scroll() -> void:
	if _scroll == null or _card_nodes.is_empty():
		return
	var vp_cx: float = float(_scroll.scroll_horizontal) + _scroll.size.x * 0.5
	var best_idx: int = 0
	var best_dist: float = INF
	for i in range(_card_nodes.size()):
		var entry: Dictionary = _card_nodes[i] as Dictionary
		var card: Control = entry.get("panel", null) as Control
		if card == null or not is_instance_valid(card):
			continue
		var card_cx: float = card.position.x + card.size.x * 0.5
		var d: float = absf(card_cx - vp_cx)
		if d < best_dist:
			best_dist = d
			best_idx = i
	var chosen_id: String = String((_card_nodes[best_idx] as Dictionary).get("id", _selected_id))
	if chosen_id != "" and chosen_id != _selected_id:
		_selected_id = chosen_id
		_apply_bg(_selected_id)
		_refresh_dots()
	_refresh_card_visuals()

func _snap_to_nearest_card() -> void:
	_update_focus_from_scroll()
	_focus_selected_card(true)

func _step_board(dir: int) -> void:
	if _boards.is_empty():
		return
	var cur_idx: int = 0
	for i in range(_boards.size()):
		if String((_boards[i] as Dictionary).get("id", "")) == _selected_id:
			cur_idx = i
			break
	var next_idx: int = (cur_idx + dir + _boards.size()) % _boards.size()
	_select_board_by_index(next_idx, true)

func _select_board_by_index(idx: int, animate: bool) -> void:
	if _boards.is_empty():
		return
	var clamped: int = clampi(idx, 0, _boards.size() - 1)
	var bid: String = String((_boards[clamped] as Dictionary).get("id", LudoCatalog.DEFAULT_BOARD_ID))
	_selected_id = bid
	_apply_bg(_selected_id)
	_refresh_card_visuals()
	_refresh_dots()
	_focus_selected_card(animate)

func _focus_selected_card(animate: bool) -> void:
	if _scroll == null or _card_nodes.is_empty():
		return
	var target_card: Control = null
	for entry_v in _card_nodes:
		var entry: Dictionary = entry_v as Dictionary
		if String(entry.get("id", "")) == _selected_id:
			target_card = entry.get("panel", null) as Control
			break
	if target_card == null or not is_instance_valid(target_card):
		return
	var desired_x: float = target_card.position.x + target_card.size.x * 0.5 - _scroll.size.x * 0.5
	var max_x: float = maxf(0.0, float(_cards_box.size.x) - _scroll.size.x)
	var clamped_x: float = clampf(desired_x, 0.0, max_x)
	if _scroll_tween != null and _scroll_tween.is_valid():
		_scroll_tween.kill()
	_drag_snap_timer = 0.0
	if animate and is_inside_tree():
		_scroll_tween = create_tween()
		_scroll_tween.tween_property(_scroll, "scroll_horizontal", int(round(clamped_x)), 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_scroll.scroll_horizontal = int(round(clamped_x))
		_last_scroll_x = float(_scroll.scroll_horizontal)

func _rebuild_cards() -> void:
	for ch in _cards_box.get_children():
		ch.queue_free()
	_card_nodes.clear()
	for b_item in _boards:
		var bd: Dictionary = b_item as Dictionary
		var card_data: Dictionary = _make_map_card(bd)
		_cards_box.add_child(card_data["panel"] as Control)
		_card_nodes.append(card_data)
	_refresh_dots()
	_refresh_card_visuals()

func _refresh_dots() -> void:
	if _dots_box == null:
		return
	for ch in _dots_box.get_children():
		ch.queue_free()
	for i in range(_boards.size()):
		var bid: String = String((_boards[i] as Dictionary).get("id", ""))
		var active: bool = (bid == _selected_id)
		var dot := Button.new()
		dot.focus_mode = Control.FOCUS_NONE
		dot.custom_minimum_size = Vector2(24 if active else 11, 10)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.82, 0.22) if active else Color(0.45, 0.62, 0.84, 0.55)
		sb.set_corner_radius_all(5)
		dot.add_theme_stylebox_override("normal", sb)
		dot.add_theme_stylebox_override("hover", sb)
		dot.add_theme_stylebox_override("pressed", sb)
		var cap_i: int = i
		dot.pressed.connect(func(): _select_board_by_index(cap_i, true))
		_dots_box.add_child(dot)

func _refresh_card_visuals() -> void:
	for entry_v in _card_nodes:
		var entry: Dictionary = entry_v as Dictionary
		var bid: String = String(entry.get("id", ""))
		var panel: PanelContainer = entry.get("panel", null) as PanelContainer
		var sb: StyleBoxFlat = entry.get("sb", null) as StyleBoxFlat
		var acc: Color = entry.get("acc", Color(0.28, 0.82, 1.0)) as Color
		if panel == null or not is_instance_valid(panel) or sb == null:
			continue
		var is_sel: bool = (bid == _selected_id)
		var target_scale: Vector2 = Vector2(1.0, 1.0) if is_sel else Vector2(0.93, 0.93)
		panel.pivot_offset = panel.size * 0.5
		panel.scale = panel.scale.lerp(target_scale, 0.35)
		panel.modulate = Color(1.0, 1.0, 1.0, 1.0) if is_sel else Color(0.76, 0.82, 0.92, 0.88)
		sb.border_color = acc.lightened(0.25) if is_sel else Color(acc.r, acc.g, acc.b, 0.45)
		sb.set_border_width_all(3 if is_sel else 2)
		sb.shadow_color = Color(acc.r, acc.g, acc.b, 0.42 if is_sel else 0.10)
		sb.shadow_size = 14 if is_sel else 4

func _make_map_card(bd: Dictionary) -> Dictionary:
	var bid: String = String(bd.get("id", "sky_island"))
	var title: String = String(bd.get("title", bid))
	var sub: String = String(bd.get("subtitle", ""))
	var meta: Dictionary = MAP_BADGES.get(bid, {"tag": "ARENA", "col": Color(0.28, 0.82, 1.0)}) as Dictionary
	var tag_txt: String = String(meta.get("tag", "ARENA"))
	var acc: Color = meta.get("col", Color(0.28, 0.82, 1.0)) as Color

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(262, 368)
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

	panel.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton:
			var mb := ev as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and not _dragging:
				if bid != _selected_id:
					_selected_id = bid
					_apply_bg(bid)
					_refresh_dots()
					_focus_selected_card(true)
	)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)

	var img_wrap := PanelContainer.new()
	img_wrap.custom_minimum_size = Vector2(0, 154)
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
	var thumb: Texture2D = LudoCatalog.get_thumb_texture(bid)
	if thumb != null:
		tr.texture = thumb
	img_wrap.add_child(tr)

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

	var t_lbl := Label.new()
	t_lbl.text = title
	t_lbl.add_theme_font_size_override("font_size", 19)
	t_lbl.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(t_lbl)

	var d_lbl := Label.new()
	d_lbl.text = sub
	d_lbl.add_theme_font_size_override("font_size", 12)
	d_lbl.add_theme_color_override("font_color", Color(0.75, 0.83, 0.95))
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	d_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(d_lbl)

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

	return {"id": bid, "panel": panel, "sb": sb, "acc": acc}

func _apply_bg(bid: String) -> void:
	if _bg_tex == null:
		return
	var path: String = "res://assets/ludo/bg_%s.jpg" % bid
	if ResourceLoader.exists(path):
		_bg_tex.texture = load(path) as Texture2D
