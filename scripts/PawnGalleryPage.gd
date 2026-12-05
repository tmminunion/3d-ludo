extends Control
# PawnGalleryPage.gd — Galeri Karakter Pion 3D (.glb) Core & Global DLC dengan Live 3D Studio Preview.

const UiTheme = preload("res://scripts/UiTheme.gd")
const LobbyKit = preload("res://scripts/LobbyKit.gd")
const PawnCatalog = preload("res://scripts/PawnCatalog.gd")
const PlayerProfile = preload("res://scripts/PlayerProfile.gd")
const TeamColors = preload("res://scripts/TeamColors.gd")

const ACCENT: Color = Color(0.18, 0.90, 1.0)
const GOLD: Color = Color(1.0, 0.82, 0.20)
const EMERALD: Color = Color(0.16, 0.96, 0.60)
const MAGENTA: Color = Color(0.88, 0.28, 1.0)

signal back_requested

var _filter: String = "all" # "all" | "core" | "dlc"
var _selected_id: String = ""
var _preview_team_idx: int = 0
var _filter_btns: Dictionary = {}
var _color_btns: Array = []

var _grid: GridContainer = null
var _preview_pivot: Node3D = null
var _preview_pedestal_mat: StandardMaterial3D = null
var _sel_name_lbl: Label = null
var _sel_meta_lbl: Label = null
var _sel_desc_lbl: Label = null
var _action_btn: Button = null
var _status_lbl: Label = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_selected_id = PlayerProfile.pawn_id()
	_build_ui()
	_refresh_filter_tabs()
	_rebuild_grid()
	_select_pawn(_selected_id)

	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and dlc.has_signal("dlc_updated") and not dlc.dlc_updated.is_connected(_on_dlc_updated):
		dlc.dlc_updated.connect(_on_dlc_updated)
	var rc_n: Node = get_node_or_null("/root/RankingClient")
	if rc_n != null and rc_n.has_signal("item_purchased") and not rc_n.is_connected("item_purchased", _on_item_purchased):
		rc_n.connect("item_purchased", _on_item_purchased)

func _on_item_purchased(ok: bool, item_id: String, msg: String) -> void:
	if not item_id.begins_with("dlc_"):
		return
	if _status_lbl != null:
		_status_lbl.text = ("🎉 " if ok else "⚠ ") + msg
	_rebuild_grid()
	_select_pawn(_selected_id)

func _process(delta: float) -> void:
	if _preview_pivot != null and is_instance_valid(_preview_pivot):
		_preview_pivot.rotation.y += delta * 0.85

func _on_dlc_updated() -> void:
	_rebuild_grid()
	_select_pawn(_selected_id)

func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/ludo/bg_rumah_adat.jpg"):
		bg.texture = load("res://assets/ludo/bg_rumah_adat.jpg") as Texture2D
	elif ResourceLoader.exists("res://assets/submenu_bg.jpg"):
		bg.texture = load("res://assets/submenu_bg.jpg") as Texture2D
	add_child(bg)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.05, 0.14, 0.52)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var root_v := VBoxContainer.new()
	root_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_v.add_theme_constant_override("margin_left", 18)
	root_v.add_theme_constant_override("margin_right", 18)
	root_v.add_theme_constant_override("margin_top", 10)
	root_v.add_theme_constant_override("margin_bottom", 10)
	root_v.add_theme_constant_override("separation", 10)
	add_child(root_v)

	var sync_btn := Button.new()
	sync_btn.text = "SYNC DLC"
	sync_btn.focus_mode = Control.FOCUS_NONE
	sync_btn.custom_minimum_size = Vector2(108, 36)
	LobbyKit.style_segment(sync_btn, true, ACCENT)
	sync_btn.pressed.connect(func():
		var dlc: Node = get_node_or_null("/root/DlcManager")
		if dlc != null and dlc.has_method("begin_startup_sync"):
			dlc.begin_startup_sync()
			if _status_lbl != null:
				_status_lbl.text = "Menyinkronkan katalog pion DLC global..."
	)
	var head := LobbyKit.sub_header("ludo", "GALERI PION 3D", 24, [sync_btn], func(): back_requested.emit())
	root_v.add_child(head)

	# Split utama: Kiri = Live 3D Studio Preview (38%), Kanan = Grid Koleksi Core + DLC (62%)
	var split := HBoxContainer.new()
	split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 14)
	root_v.add_child(split)

	# --- PANEL KIRI: 3D STUDIO PREVIEW ---
	var left_panel := LobbyKit.hud_panel("PREVIEW 3D LIVE", GOLD)
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.40
	split.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 8)
	left_panel.body.add_child(lv)

	var vp_frame := PanelContainer.new()
	vp_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vp_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var vpsb := StyleBoxFlat.new()
	vpsb.bg_color = Color(0.03, 0.07, 0.18, 0.92)
	vpsb.border_color = Color(0.18, 0.90, 1.0, 0.55)
	vpsb.set_border_width_all(2)
	vpsb.set_corner_radius_all(12)
	vp_frame.add_theme_stylebox_override("panel", vpsb)
	lv.add_child(vp_frame)

	var svc := SubViewportContainer.new()
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.stretch = true
	vp_frame.add_child(svc)

	var svp := SubViewport.new()
	svp.transparent_bg = true
	svp.own_world_3d = true
	svp.msaa_3d = Viewport.MSAA_2X
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(svp)

	var stage := Node3D.new()
	svp.add_child(stage)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.15, 2.75)
	cam.fov = 38.0
	stage.add_child(cam)
	cam.look_at(Vector3(0.0, 0.72, 0.0), Vector3.UP)

	var key_l := DirectionalLight3D.new()
	key_l.rotation_degrees = Vector3(-38.0, 32.0, 0.0)
	key_l.light_energy = 1.65
	stage.add_child(key_l)

	var rim_l := DirectionalLight3D.new()
	rim_l.rotation_degrees = Vector3(-18.0, -145.0, 0.0)
	rim_l.light_color = Color(0.45, 0.88, 1.0)
	rim_l.light_energy = 0.95
	stage.add_child(rim_l)

	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.58, 0.68, 0.88)
	env.ambient_light_energy = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)

	# Pedestal neon di bawah pion
	var ped := MeshInstance3D.new()
	var pcm := CylinderMesh.new()
	pcm.top_radius = 0.64
	pcm.bottom_radius = 0.72
	pcm.height = 0.10
	ped.mesh = pcm
	ped.position = Vector3(0.0, -0.05, 0.0)
	_preview_pedestal_mat = StandardMaterial3D.new()
	_preview_pedestal_mat.albedo_color = Color(0.08, 0.18, 0.36)
	_preview_pedestal_mat.metallic = 0.55
	_preview_pedestal_mat.roughness = 0.25
	_preview_pedestal_mat.emission_enabled = true
	_preview_pedestal_mat.emission = Color(0.18, 0.75, 1.0)
	_preview_pedestal_mat.emission_energy_multiplier = 0.55
	ped.material_override = _preview_pedestal_mat
	stage.add_child(ped)

	_preview_pivot = Node3D.new()
	stage.add_child(_preview_pivot)

	# Tombol uji 4 warna tim
	var col_row := HBoxContainer.new()
	col_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col_row.add_theme_constant_override("separation", 8)
	lv.add_child(col_row)
	col_row.add_child(UiTheme.label("WARNA TIM:", 11, Color(0.74, 0.88, 1.0), 2))
	var team_cols: Array = [Color(0.96, 0.24, 0.30), Color(0.20, 0.62, 1.0), Color(0.16, 0.86, 0.44), Color(1.0, 0.80, 0.16)]
	for ci in range(team_cols.size()):
		var c_idx: int = ci
		var cb := Button.new()
		cb.focus_mode = Control.FOCUS_NONE
		cb.custom_minimum_size = Vector2(30, 26)
		var csb := StyleBoxFlat.new()
		csb.bg_color = team_cols[ci] as Color
		csb.set_corner_radius_all(8)
		csb.border_color = Color(1, 1, 1, 0.85)
		csb.set_border_width_all(2)
		cb.add_theme_stylebox_override("normal", csb)
		cb.add_theme_stylebox_override("hover", csb)
		cb.add_theme_stylebox_override("pressed", csb)
		cb.pressed.connect(func():
			_preview_team_idx = c_idx
			_refresh_3d_preview()
		)
		col_row.add_child(cb)
		_color_btns.append(cb)

	_sel_name_lbl = UiTheme.label("Buddy Klasik", 18, GOLD, 4)
	_sel_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(_sel_name_lbl)

	_sel_meta_lbl = UiTheme.label("BAWAAN · COMMON", 11, ACCENT, 2)
	_sel_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(_sel_meta_lbl)

	_sel_desc_lbl = UiTheme.label("", 12, Color(0.84, 0.92, 1.0), 2)
	_sel_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sel_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(_sel_desc_lbl)

	_action_btn = Button.new()
	_action_btn.text = "PAKAI PION"
	_action_btn.focus_mode = Control.FOCUS_NONE
	_action_btn.custom_minimum_size = Vector2(0, 44)
	_action_btn.pressed.connect(_on_action_pressed)
	lv.add_child(_action_btn)

	# --- PANEL KANAN: FILTER + GRID KARAKTER ---
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.size_flags_stretch_ratio = 0.60
	right_v.add_theme_constant_override("separation", 8)
	split.add_child(right_v)

	var f_row := HBoxContainer.new()
	f_row.add_theme_constant_override("separation", 8)
	right_v.add_child(f_row)
	for spec in [["all", "SEMUA"], ["core", "BAWAAN (CORE)"], ["dlc", "DLC GLOBAL"]]:
		var fid: String = String(spec[0])
		var fb := Button.new()
		fb.text = String(spec[1])
		fb.focus_mode = Control.FOCUS_NONE
		fb.custom_minimum_size = Vector2(130, 36)
		fb.pressed.connect(func():
			_filter = fid
			_refresh_filter_tabs()
			_rebuild_grid()
		)
		f_row.add_child(fb)
		_filter_btns[fid] = fb

	var list_panel := LobbyKit.hud_panel("KOLEKSI KARAKTER PION", ACCENT)
	list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_child(list_panel)

	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.scroll_deadzone = 12
	list_panel.body.add_child(sc)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 10)
	_grid.add_theme_constant_override("v_separation", 10)
	sc.add_child(_grid)

	_status_lbl = UiTheme.label("Pilih karakter pion untuk pratinjau 3D dan pasang ke pertandingan.", 12, Color(0.80, 0.92, 1.0), 2)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_v.add_child(_status_lbl)

func _refresh_filter_tabs() -> void:
	for k in _filter_btns.keys():
		LobbyKit.style_segment(_filter_btns[k] as Button, String(k) == _filter, ACCENT)

func _filtered_pawns() -> Array:
	var all_p: Array = PawnCatalog.all_pawns()
	if _filter == "all":
		return all_p
	var out: Array = []
	for p in all_p:
		if String((p as Dictionary).get("source", "core")) == _filter:
			out.append(p)
	return out

func _rebuild_grid() -> void:
	if _grid == null:
		return
	for ch in _grid.get_children():
		ch.queue_free()

	var pawns: Array = _filtered_pawns()
	var equipped: String = PlayerProfile.pawn_id()
	if pawns.is_empty():
		var emp := UiTheme.label("Belum ada pion DLC global. Klik SYNC DLC untuk mengecek server.", 13, Color(0.72, 0.84, 0.98), 2)
		_grid.add_child(emp)
		return

	for item in pawns:
		var d: Dictionary = item as Dictionary
		var pid: String = String(d.get("id", ""))
		var is_sel: bool = (pid == _selected_id)
		var is_eq: bool = (pid == equipped)
		var is_dlc: bool = (String(d.get("source", "core")) == "dlc")
		var is_inst: bool = bool(d.get("installed", false))

		var card := Button.new()
		card.focus_mode = Control.FOCUS_NONE
		card.custom_minimum_size = Vector2(0, 146)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var csb := StyleBoxFlat.new()
		csb.bg_color = Color(0.06, 0.14, 0.30, 0.94) if is_sel else Color(0.03, 0.08, 0.20, 0.88)
		csb.border_color = GOLD if is_eq else (ACCENT if is_sel else Color(0.24, 0.48, 0.72, 0.65))
		csb.set_border_width_all(3 if (is_sel or is_eq) else 1)
		csb.set_corner_radius_all(12)
		card.add_theme_stylebox_override("normal", csb)
		card.add_theme_stylebox_override("hover", csb)
		card.add_theme_stylebox_override("pressed", csb)
		card.pressed.connect(func(): _select_pawn(pid))
		_grid.add_child(card)

		var vb := VBoxContainer.new()
		vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vb.offset_left = 8
		vb.offset_right = -8
		vb.offset_top = 8
		vb.offset_bottom = -8
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var th_rect := TextureRect.new()
		th_rect.custom_minimum_size = Vector2(72, 72)
		th_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		th_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		th_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		th_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tex: Texture2D = PawnCatalog.load_thumb(d)
		if tex != null:
			th_rect.texture = tex
		vb.add_child(th_rect)

		var nm_l := UiTheme.label(String(d.get("name", pid)), 13, GOLD if is_eq else Color(0.98, 0.99, 1.0), 3)
		nm_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(nm_l)

		var badge_txt: String = "★ TERPASANG" if is_eq else (("DLC · SIAP" if is_inst else "UNDUH DLC") if is_dlc else "CORE · BAWAAN")
		var badge_col: Color = EMERALD if is_eq else (MAGENTA if is_dlc else ACCENT)
		var bg_l := UiTheme.label(badge_txt, 10, badge_col, 2)
		bg_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bg_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(bg_l)

func _select_pawn(pid: String) -> void:
	_selected_id = pid
	var info: Dictionary = PawnCatalog.find_pawn(pid)
	var is_eq: bool = (pid == PlayerProfile.pawn_id())
	var is_dlc: bool = (String(info.get("source", "core")) == "dlc")
	var is_inst: bool = bool(info.get("installed", false))

	if _sel_name_lbl != null:
		_sel_name_lbl.text = String(info.get("name", pid))
	if _sel_meta_lbl != null:
		var src_s: String = "DLC GLOBAL" if is_dlc else "BAWAAN (CORE)"
		_sel_meta_lbl.text = "%s  ·  %s" % [src_s, String(info.get("rarity", "RARE"))]
	if _sel_desc_lbl != null:
		_sel_desc_lbl.text = String(info.get("desc", ""))

	if _action_btn != null:
		if is_eq:
			_action_btn.text = "✓ SEDANG DIPAKAI"
			_action_btn.disabled = true
			LobbyKit.style_segment(_action_btn, true, EMERALD)
		elif bool(info.get("locked", false)):
			var lk: String = String(info.get("lock_badge", "🔒"))
			if bool(info.get("can_buy", false)):
				_action_btn.text = "BELI %d VP" % int(info.get("unlock_cost", 0))
				_action_btn.disabled = false
				LobbyKit.style_segment(_action_btn, true, GOLD)
			else:
				_action_btn.text = "%s TERKUNCI" % lk
				_action_btn.disabled = true
				LobbyKit.style_segment(_action_btn, false, MAGENTA)
			if _sel_desc_lbl != null:
				_sel_desc_lbl.text = "%s\n%s" % [String(info.get("desc", "")), String(info.get("unlock_hint", ""))]
		elif is_inst:
			_action_btn.text = "PAKAI PION INI"
			_action_btn.disabled = false
			LobbyKit.style_segment(_action_btn, true, GOLD)
		else:
			_action_btn.text = "UNDUH DLC (.GLB)"
			_action_btn.disabled = false
			LobbyKit.style_segment(_action_btn, true, MAGENTA)

	_refresh_3d_preview()
	_rebuild_grid()

func _refresh_3d_preview() -> void:
	if _preview_pivot == null:
		return
	for ch in _preview_pivot.get_children():
		ch.queue_free()
	var team_cols: Array = [Color(0.96, 0.24, 0.30), Color(0.20, 0.62, 1.0), Color(0.16, 0.86, 0.44), Color(1.0, 0.80, 0.16)]
	var tcol: Color = team_cols[clampi(_preview_team_idx, 0, team_cols.size() - 1)] as Color
	if _preview_pedestal_mat != null:
		_preview_pedestal_mat.emission = tcol
	var res: Dictionary = PawnCatalog.instantiate_pawn(_selected_id, tcol)
	var node: Node3D = res.get("node", null) as Node3D
	if node != null:
		_preview_pivot.add_child(node)

func _on_action_pressed() -> void:
	var info: Dictionary = PawnCatalog.find_pawn(_selected_id)
	var is_inst: bool = bool(info.get("installed", false))
	if bool(info.get("locked", false)):
		var rc: Node = get_node_or_null("/root/RankingClient")
		if bool(info.get("can_buy", false)) and rc != null and rc.has_method("buy_cosmetic"):
			if _status_lbl != null:
				_status_lbl.text = "Membeli pion '%s'..." % String(info.get("name", _selected_id))
			rc.call("buy_cosmetic", "dlc_" + _selected_id)
		elif _status_lbl != null:
			_status_lbl.text = String(info.get("unlock_hint", "Pion ini masih terkunci."))
		return
	if is_inst:
		PlayerProfile.set_pawn_id(_selected_id)
		if _status_lbl != null:
			_status_lbl.text = "Pion '%s' berhasil dipasang! Akan digunakan pada pertandingan berikutnya." % String(info.get("name", _selected_id))
		_select_pawn(_selected_id)
		return

	# Unduh paket Global DLC kind="pawn"
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and dlc.has_method("download_package"):
		dlc.download_package(_selected_id)
		if _status_lbl != null:
			_status_lbl.text = "Mengunduh model 3D '%s' dari server DLC global..." % String(info.get("name", _selected_id))
