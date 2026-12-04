extends VBoxContainer
# LudoLobby.gd — Sub-menu persiapan pertandingan 3D Ludo:
# Kiri: Preview 3D karakter pion (.glb) live + pilihan karakter GLB + warna pion.
# Kanan: Banner map aktif + 2 tab rapi (Pertandingan & Dadu/Bendera) + tombol START.

const UiTheme = preload("res://scripts/UiTheme.gd")
const LobbyKit = preload("res://scripts/LobbyKit.gd")
const TeamColors = preload("res://scripts/TeamColors.gd")
const PawnCatalog = preload("res://scripts/PawnCatalog.gd")
const PlayerProfile = preload("res://scripts/PlayerProfile.gd")
const LudoCatalog = preload("res://modes/ludo/LudoCatalog.gd")
const LudoMabarScript = preload("res://modes/ludo/LudoMabar.gd")

const ACCENT: Color = Color(0.24, 0.88, 1.0)
const GOLD: Color = Color(1.0, 0.84, 0.20)
const START_TXT: String = "START LUDO 3D »"

signal back_requested
signal state_changed(state: Dictionary)
signal start_mode_requested(mode_id: String, options: Dictionary)
signal change_map_requested

var _state: Dictionary = {"map": "sky_island", "diff": "normal", "pc": 0, "ec": 1}
var _player_count: int = 4     # 2 (1v1 Diagonal) | 4 (4 Pemain)
var _pawns_per_player: int = 4 # 4 (Klasik) | 2 (Cepat)
var _board_id: String = LudoCatalog.DEFAULT_BOARD_ID
var _dice_id: String = LudoCatalog.DEFAULT_DICE_ID
var _flag_id: String = LudoCatalog.DEFAULT_FLAG_ID
var _pawn_id: String = PawnCatalog.DEFAULT_PAWN_ID

var _swatches: Dictionary = {}
var _count_btns: Dictionary = {}
var _format_btns: Dictionary = {}
var _board_ids: Array = []
var _pawn_list: Array = []
var _pawn_scroll: ScrollContainer = null
var _pawn_row: HBoxContainer = null
var _pawn_btns: Dictionary = {}
var _pawn_idx_lbl: Label = null
var _dice_grid: GridContainer = null
var _dice_btns: Dictionary = {}
var _flag_grid: GridContainer = null
var _flag_btns: Dictionary = {}
var _diff_btns: Dictionary = {}
var _play_mode: String = "offline" # "offline" (VS AI) | "online" (Mabar / Quick Match)
var _mode_btns: Dictionary = {}
var _ai_row: Control = null
var _online_box: PanelContainer = null
var _online_idle_box: VBoxContainer = null
var _online_room_box: VBoxContainer = null
var _online_code_in: LineEdit = null
var _online_status_lbl: Label = null
var _online_room_title: Label = null
var _online_roster_lbl: Label = null
var _quick_matching: bool = false

# Tab panel kanan: "match" (Pertandingan) | "cosmetic" (Dadu & Bendera)
var _right_tab: String = "match"
var _tab_btns: Dictionary = {}
var _tab_match_box: VBoxContainer = null
var _tab_cosmetic_box: ScrollContainer = null

# Sub-menu controls
var _sub_back_btn: Button = null

# Panggung 3D live di kiri (karakter .glb + warna pion)
var _team_title: Label = null
var _rarity_pill: Label = null
var _stage_frame: LobbyKit.HexMediaFrame = null
var _stage_pill: Label = null
var _preview_cam: Camera3D = null
var _preview_pivot: Node3D = null
var _preview_pedestal_mat: StandardMaterial3D = null
var _preview_last_key: String = ""

# Badge map aktif di kanan
var _board_title_lbl: Label = null
var _board_sub_lbl: Label = null
var _board_idx_lbl: Label = null

var _summary_lbl: Label = null
var _start_btn: Button = null
var _mabar_btn: Button = null
var _mabar_modal: Control = null
var _mabar_peer_colors: Dictionary = {} # peerId -> indeks warna TeamColors (0..3)

const PAWN_COLOR_ICONS: Dictionary = {
	0: "res://assets/ludo/pawn_blue.jpg",
	1: "res://assets/ludo/pawn_red.jpg",
	2: "res://assets/ludo/pawn_yellow.jpg",
	3: "res://assets/ludo/pawn_green.jpg",
}

static func _load_pawn_color_icon(team_idx: int) -> Texture2D:
	var path: String = String(PAWN_COLOR_ICONS.get(team_idx, ""))
	if path == "" or not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		return null
	var img: Image = tex.get_image()
	if img != null:
		img = img.duplicate() as Image
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var w: int = img.get_width()
		var h: int = img.get_height()
		var rad_f: float = float(mini(w, h)) * 0.5
		var cx: float = float(w) * 0.5
		var cy: float = float(h) * 0.5
		for y in range(h):
			for x in range(w):
				var dx: float = float(x) + 0.5 - cx
				var dy: float = float(y) + 0.5 - cy
				var dist: float = sqrt(dx * dx + dy * dy)
				if dist >= rad_f:
					img.set_pixel(x, y, Color(0, 0, 0, 0))
				elif dist > rad_f - 1.5:
					var a: float = clampf((rad_f - dist) / 1.5, 0.0, 1.0)
					var c: Color = img.get_pixel(x, y)
					img.set_pixel(x, y, Color(c.r, c.g, c.b, a))
		return ImageTexture.create_from_image(img)
	return tex

func _ready() -> void:
	LobbyKit.mode_accent = ACCENT
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 12)
	_pawn_id = PlayerProfile.pawn_id()
	_build_ui()
	if _preview_cam != null and _preview_cam.is_inside_tree():
		_preview_cam.look_at(Vector3(0.0, 0.70, 0.0), Vector3.UP)
	MabarNet.status_changed.connect(_on_mabar_changed)
	MabarNet.roster_updated.connect(_on_mabar_roster)
	MabarNet.match_started.connect(_on_mabar_match_started)
	MabarNet.packet_received.connect(_on_mabar_packet)
	MabarNet.open_rooms_loaded.connect(_on_open_rooms_loaded)
	if _play_mode == "online" and not _net_active():
		_start_quick_match()
		return
	if _net_active():
		_play_mode = "online"
	_connect_dlc()
	_rebuild_board_list()
	_rebuild_pawn_buttons()
	_rebuild_dice_buttons()
	_rebuild_flag_buttons()
	_set_right_tab("match")
	_refresh_option_buttons()
	sync_state(_state)

func _process(delta: float) -> void:
	if _preview_pivot != null and is_instance_valid(_preview_pivot):
		_preview_pivot.rotation.y += delta * 0.75

func _exit_tree() -> void:
	if MabarNet.status_changed.is_connected(_on_mabar_changed):
		MabarNet.status_changed.disconnect(_on_mabar_changed)
	if MabarNet.roster_updated.is_connected(_on_mabar_roster):
		MabarNet.roster_updated.disconnect(_on_mabar_roster)
	if MabarNet.match_started.is_connected(_on_mabar_match_started):
		MabarNet.match_started.disconnect(_on_mabar_match_started)
	if MabarNet.packet_received.is_connected(_on_mabar_packet):
		MabarNet.packet_received.disconnect(_on_mabar_packet)
	if MabarNet.open_rooms_loaded.is_connected(_on_open_rooms_loaded):
		MabarNet.open_rooms_loaded.disconnect(_on_open_rooms_loaded)

func _connect_dlc() -> void:
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and dlc.has_signal("dlc_updated") and not dlc.dlc_updated.is_connected(_on_dlc_updated):
		dlc.dlc_updated.connect(_on_dlc_updated)

func _on_dlc_updated() -> void:
	_rebuild_board_list()
	_rebuild_pawn_buttons()
	_rebuild_dice_buttons()
	_rebuild_flag_buttons()
	_refresh_3d_preview(true)
	_refresh_option_buttons()

# ---------------------------------------------------------------- HEADER BERSIH (TANPA TABRAKAN)
func _build_ui() -> void:
	add_child(_build_clean_header())
	add_child(_build_sub_menu_view())

func _build_clean_header() -> Control:
	var head := HBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.custom_minimum_size = Vector2(0, 62)
	head.add_theme_constant_override("separation", 12)
	head.alignment = BoxContainer.ALIGNMENT_CENTER

	var back := LobbyKit.cyber_back("KEMBALI", Color(0.18, 0.88, 1.0), Vector2(142, 46))
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func(): back_requested.emit())
	head.add_child(back)

	var ph := LobbyKit.profile_hud()
	ph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(ph)

	var sp_l := Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(sp_l)

	var title_lbl := UiTheme.label("LUDO 3D", 24, GOLD, 5)
	title_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(title_lbl)

	var sp_r := Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(sp_r)

	_mabar_btn = LobbyKit.hex_btn("◈ MABAR", Color(0.10, 0.70, 0.95), 15, Vector2(142, 46))
	_mabar_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_mabar_btn.pressed.connect(_toggle_mabar)
	head.add_child(_mabar_btn)

	return head

# ---------------------------------------------------------------- BODY SUB-MENU (2 KOLOM LEGA)
func _build_sub_menu_view() -> Control:
	var body := HBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)

	# --- KOLOM KIRI: Preview 3D Karakter GLB + Pilih GLB + Pilih Warna ---
	_rarity_pill = LobbyKit.pill("COMMON", ACCENT, Color(1, 1, 1))
	var left := LobbyKit.hud_panel("KARAKTER & PION 3D", ACCENT, [_rarity_pill])
	left.size_flags_stretch_ratio = 1.0
	body.add_child(left)
	_team_title = left.title_label
	var lcol: VBoxContainer = left.body
	lcol.add_theme_constant_override("separation", 10)

	# Baris panggung 3D live dengan tombol geser karakter GLB
	var stage_row := HBoxContainer.new()
	stage_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_row.add_theme_constant_override("separation", 8)
	lcol.add_child(stage_row)

	var prev_p := LobbyKit.nav_btn("◀", Vector2(38, 56))
	prev_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prev_p.pressed.connect(func(): _pick_pawn_step(-1))
	stage_row.add_child(prev_p)

	_stage_frame = LobbyKit.HexMediaFrame.new(Color(0.14, 0.84, 1.0, 0.95), 22.0, 2.5, 0.45)
	_stage_frame.custom_minimum_size = Vector2(0, 175)
	stage_row.add_child(_stage_frame)

	_build_3d_stage_inside(_stage_frame.content)

	var next_p := LobbyKit.nav_btn("▶", Vector2(38, 56))
	next_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	next_p.pressed.connect(func(): _pick_pawn_step(1))
	stage_row.add_child(next_p)

	# Pill nama karakter + warna aktif
	var pill_mc := MarginContainer.new()
	pill_mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill_mc.add_theme_constant_override("margin_left", 44)
	pill_mc.add_theme_constant_override("margin_right", 44)
	lcol.add_child(pill_mc)
	_stage_pill = LobbyKit.pill("★ BUDDY KLASIK · BIRU", UiTheme.COL_GOLD, Color(1, 1, 1))
	_stage_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_pill.clip_text = true
	pill_mc.add_child(_stage_pill)

	# Pilihan Karakter 3D (.glb)
	var pawn_box := PanelContainer.new()
	pawn_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pawn_box.add_theme_stylebox_override("panel", LobbyKit.neon_box(Color(0.04, 0.09, 0.22, 0.90), 14, Color(0.20, 0.80, 1.0, 0.50), 2, 0.18, 8))
	lcol.add_child(pawn_box)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	pawn_box.add_child(pv)

	var phdr := HBoxContainer.new()
	phdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.add_child(phdr)
	var plbl := UiTheme.label("MODEL KARAKTER 3D", 13, Color(0.72, 0.94, 1.0), 3)
	plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	plbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	phdr.add_child(plbl)
	_pawn_idx_lbl = UiTheme.label("1 / 6", 12, GOLD, 2)
	_pawn_idx_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	phdr.add_child(_pawn_idx_lbl)

	var pstrip := HBoxContainer.new()
	pstrip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pstrip.add_theme_constant_override("separation", 6)
	pv.add_child(pstrip)

	var p_left := Button.new()
	p_left.text = "◀"
	p_left.focus_mode = Control.FOCUS_NONE
	p_left.custom_minimum_size = Vector2(40, 50)
	p_left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p_left.add_theme_font_size_override("font_size", 18)
	_style_opt(p_left, false, ACCENT)
	p_left.pressed.connect(func(): _scroll_pawn_row(-280))
	pstrip.add_child(p_left)

	_pawn_scroll = ScrollContainer.new()
	_pawn_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pawn_scroll.custom_minimum_size = Vector2(0, 62)
	_pawn_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pawn_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_pawn_scroll.scroll_deadzone = 14
	_pawn_scroll.follow_focus = false
	_pawn_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	pstrip.add_child(_pawn_scroll)

	_pawn_row = HBoxContainer.new()
	_pawn_row.add_theme_constant_override("separation", 8)
	_pawn_row.mouse_filter = Control.MOUSE_FILTER_PASS
	_pawn_scroll.add_child(_pawn_row)

	var p_right := Button.new()
	p_right.text = "▶"
	p_right.focus_mode = Control.FOCUS_NONE
	p_right.custom_minimum_size = Vector2(40, 50)
	p_right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p_right.add_theme_font_size_override("font_size", 18)
	_style_opt(p_right, false, ACCENT)
	p_right.pressed.connect(func(): _scroll_pawn_row(280))
	pstrip.add_child(p_right)

	# Pilihan Warna Pion (ringkas & lega)
	var color_box := PanelContainer.new()
	color_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	color_box.add_theme_stylebox_override("panel", LobbyKit.neon_box(Color(0.04, 0.09, 0.22, 0.90), 14, Color(0.14, 0.78, 1.0, 0.50), 2, 0.18, 8))
	lcol.add_child(color_box)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 6)
	color_box.add_child(cv)
	var clbl := UiTheme.label("WARNA PION KAMU", 13, Color(0.72, 0.94, 1.0), 3)
	clbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cv.add_child(clbl)

	var bar := HBoxContainer.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_theme_constant_override("separation", 8)
	cv.add_child(bar)
	for i in range(TeamColors.NAMES.size()):
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 48)
		var p_tex: Texture2D = _load_pawn_color_icon(i)
		if p_tex != null:
			b.icon = p_tex
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_constant_override("icon_max_width", 32)
		var cap_i: int = i
		b.pressed.connect(func(): _pick_color(cap_i))
		bar.add_child(b)
		_swatches[i] = b

	# --- KOLOM KANAN: Map Aktif + 2 Tab (Pertandingan | Dadu & Bendera) + START ---
	var right := LobbyKit.hud_panel("PENGATURAN MAIN", GOLD)
	right.size_flags_stretch_ratio = 1.12
	body.add_child(right)
	var rcol: VBoxContainer = right.body
	rcol.add_theme_constant_override("separation", 12)

	# 1. Banner Map Aktif (tetap di atas, bersih)
	var map_bar := HBoxContainer.new()
	map_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_bar.add_theme_constant_override("separation", 10)
	rcol.add_child(map_bar)

	var map_info_box := PanelContainer.new()
	map_info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_info_box.add_theme_stylebox_override("panel", LobbyKit.box(Color(0.05, 0.11, 0.24), 14, GOLD, 2, 12, 8))
	map_bar.add_child(map_info_box)

	var miv := VBoxContainer.new()
	miv.add_theme_constant_override("separation", 3)
	map_info_box.add_child(miv)

	var mt_row := HBoxContainer.new()
	mt_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mt_row.add_theme_constant_override("separation", 8)
	miv.add_child(mt_row)

	_board_title_lbl = UiTheme.label("CANDY LOLLIPOP", 16, Color(1, 1, 1), 4)
	_board_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_board_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mt_row.add_child(_board_title_lbl)

	_board_idx_lbl = UiTheme.label("1 / 7", 12, GOLD, 2)
	_board_idx_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	mt_row.add_child(_board_idx_lbl)

	_board_sub_lbl = UiTheme.label("Panggung 3D Ludo", 12, Color(0.80, 0.92, 1.0), 2)
	_board_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_board_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	miv.add_child(_board_sub_lbl)

	_sub_back_btn = LobbyKit.hex_btn("◀ GANTI MAP", GOLD, 13, Vector2(134, 48))
	_sub_back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_sub_back_btn.pressed.connect(func(): change_map_requested.emit())
	map_bar.add_child(_sub_back_btn)

	# 2. Navigasi 2 Tab agar panel kanan lega & tidak padat
	var tab_wrap := PanelContainer.new()
	tab_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_wrap.add_theme_stylebox_override("panel", LobbyKit.box(Color(0.04, 0.09, 0.20), 16, Color(0.20, 0.65, 0.90, 0.55), 2, 4, 4))
	rcol.add_child(tab_wrap)

	var tab_row := HBoxContainer.new()
	tab_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_row.add_theme_constant_override("separation", 6)
	tab_wrap.add_child(tab_row)

	for tspec in [["match", "⚙ PERTANDINGAN"], ["cosmetic", "🎲 DADU & BENDERA"]]:
		var tid: String = String(tspec[0])
		var tb := _seg_btn(String(tspec[1]))
		tb.custom_minimum_size = Vector2(0, 38)
		tb.pressed.connect(func(): _set_right_tab(tid))
		tab_row.add_child(tb)
		_tab_btns[tid] = tb

	# 3A. Tab PERTANDINGAN (lega, 4 baris rapi tanpa scrollbar)
	_tab_match_box = VBoxContainer.new()
	_tab_match_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_match_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tab_match_box.add_theme_constant_override("separation", 14)
	rcol.add_child(_tab_match_box)

	var mdr := _seg_row("MODE", ACCENT)
	_tab_match_box.add_child(mdr[0])
	for entry in [["offline", "OFFLINE · VS AI"], ["online", "ONLINE · MABAR"]]:
		var mid: String = String(entry[0])
		var mb := _seg_btn(String(entry[1]))
		mb.pressed.connect(func(): _set_play_mode(mid))
		(mdr[1] as HBoxContainer).add_child(mb)
		_mode_btns[mid] = mb

	var cnt := _seg_row("PEMAIN", UiTheme.COL_GOLD)
	_tab_match_box.add_child(cnt[0])
	for entry in [[2, "2P · 1v1"], [4, "4P · vs 3 AI"]]:
		var n_p: int = int(entry[0])
		var b := _seg_btn(String(entry[1]))
		b.pressed.connect(func():
			_player_count = n_p
			_refresh_option_buttons()
		)
		(cnt[1] as HBoxContainer).add_child(b)
		_count_btns[n_p] = b

	var fmt := _seg_row("FORMAT", UiTheme.COL_GOLD)
	_tab_match_box.add_child(fmt[0])
	for entry in [[4, "KLASIK (4 PION)"], [2, "CEPAT (2 PION)"]]:
		var n_pw: int = int(entry[0])
		var b := _seg_btn(String(entry[1]))
		b.pressed.connect(func():
			_pawns_per_player = n_pw
			_refresh_option_buttons()
		)
		(fmt[1] as HBoxContainer).add_child(b)
		_format_btns[n_pw] = b

	var dfr := _seg_row("AI LEVEL", UiTheme.COL_GOLD)
	_ai_row = dfr[0] as Control
	_tab_match_box.add_child(_ai_row)
	for entry in [["easy", "EASY"], ["normal", "NORMAL"], ["hard", "HARD"]]:
		var did: String = String(entry[0])
		var b := _seg_btn(String(entry[1]))
		b.pressed.connect(func():
			_state["diff"] = did
			state_changed.emit(_state.duplicate())
			_refresh_option_buttons()
		)
		(dfr[1] as HBoxContainer).add_child(b)
		_diff_btns[did] = b

	_online_box = _build_online_inline_panel()
	_online_box.visible = false
	_tab_match_box.add_child(_online_box)

	# 3B. Tab DADU & BENDERA (grid 2 kolom bersih — tidak ada teks terpotong atau scrollbar tumpang tindih)
	_tab_cosmetic_box = ScrollContainer.new()
	_tab_cosmetic_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tab_cosmetic_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tab_cosmetic_box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_tab_cosmetic_box.visible = false
	rcol.add_child(_tab_cosmetic_box)

	var cos_mc := MarginContainer.new()
	cos_mc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cos_mc.add_theme_constant_override("margin_right", 8)
	cos_mc.add_theme_constant_override("margin_top", 2)
	cos_mc.add_theme_constant_override("margin_bottom", 6)
	_tab_cosmetic_box.add_child(cos_mc)

	var cos_v := VBoxContainer.new()
	cos_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cos_v.add_theme_constant_override("separation", 12)
	cos_mc.add_child(cos_v)

	var dlbl := UiTheme.label("SKIN DADU 3D", 13, Color(0.84, 0.66, 1.0), 3)
	dlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cos_v.add_child(dlbl)

	_dice_grid = GridContainer.new()
	_dice_grid.columns = 2
	_dice_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dice_grid.add_theme_constant_override("h_separation", 8)
	_dice_grid.add_theme_constant_override("v_separation", 8)
	cos_v.add_child(_dice_grid)

	var flbl := UiTheme.label("BENDERA MARKAS", 13, Color(1.0, 0.64, 0.42), 3)
	flbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cos_v.add_child(flbl)

	_flag_grid = GridContainer.new()
	_flag_grid.columns = 2
	_flag_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flag_grid.add_theme_constant_override("h_separation", 8)
	_flag_grid.add_theme_constant_override("v_separation", 8)
	cos_v.add_child(_flag_grid)

	# 4. Ringkasan singkat + tombol START di bawah
	_summary_lbl = UiTheme.label("4P · 4 Pion · Buddy Klasik · Candy Lollipop", 12, Color(0.76, 0.94, 1.0), 3)
	_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rcol.add_child(_summary_lbl)

	_start_btn = LobbyKit.cta(START_TXT, ACCENT, 64.0, 24)
	_start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_start_btn.pressed.connect(_on_start_pressed)
	rcol.add_child(_start_btn)

	return body

func _build_3d_stage_inside(parent_ctrl: Control) -> void:
	var bg_grad := ColorRect.new()
	bg_grad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_grad.color = Color(0.03, 0.08, 0.20, 0.92)
	bg_grad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent_ctrl.add_child(bg_grad)

	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent_ctrl.add_child(svc)

	var svp := SubViewport.new()
	svp.transparent_bg = true
	svp.own_world_3d = true
	svp.msaa_3d = Viewport.MSAA_2X
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(svp)

	var stage := Node3D.new()
	svp.add_child(stage)

	_preview_cam = Camera3D.new()
	_preview_cam.position = Vector3(0.0, 1.12, 2.65)
	_preview_cam.fov = 38.0
	stage.add_child(_preview_cam)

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

	var ped := MeshInstance3D.new()
	var pcm := CylinderMesh.new()
	pcm.top_radius = 0.62
	pcm.bottom_radius = 0.70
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

func _seg_row(label_txt: String, label_col: Color) -> Array:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	var l := UiTheme.label(label_txt, 13, label_col, 4)
	l.custom_minimum_size = Vector2(88, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.add_child(l)
	var seg := PanelContainer.new()
	seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seg.add_theme_stylebox_override("panel", LobbyKit.box(Color(0.05, 0.10, 0.22), 16, UiTheme.COL_OUTLINE, 2, 4, 4))
	row.add_child(seg)
	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 6)
	seg.add_child(hb)
	return [row, hb]

func _seg_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(84, 42)
	b.add_theme_font_size_override("font_size", 14)
	return b

func _set_right_tab(tab_id: String) -> void:
	_right_tab = "cosmetic" if tab_id == "cosmetic" else "match"
	if _tab_match_box != null:
		_tab_match_box.visible = (_right_tab == "match")
	if _tab_cosmetic_box != null:
		_tab_cosmetic_box.visible = (_right_tab == "cosmetic")
	for k in _tab_btns.keys():
		var col: Color = ACCENT if String(k) == "match" else GOLD
		_style_opt(_tab_btns[k] as Button, String(k) == _right_tab, col)

# ---------------------------------------------------------------- DAFTAR PAPAN / PION GLB / DADU / BENDERA
func _rebuild_board_list() -> void:
	_board_ids = LudoCatalog.list_board_ids()
	if not _board_ids.has(_board_id) and not _board_ids.is_empty():
		_board_id = String(_board_ids[0])

func _rebuild_pawn_buttons() -> void:
	if _pawn_row == null:
		return
	for ch in _pawn_row.get_children():
		ch.queue_free()
	_pawn_btns.clear()
	_pawn_list = PawnCatalog.all_pawns()

	var found_cur: bool = false
	for p in _pawn_list:
		if String((p as Dictionary).get("id", "")) == _pawn_id:
			found_cur = true
			break
	if not found_cur and not _pawn_list.is_empty():
		_pawn_id = String((_pawn_list[0] as Dictionary).get("id", PawnCatalog.DEFAULT_PAWN_ID))

	for p_item in _pawn_list:
		var info: Dictionary = p_item as Dictionary
		var pid: String = String(info.get("id", ""))
		var pname: String = String(info.get("name", pid))
		var is_inst: bool = bool(info.get("installed", false))
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.custom_minimum_size = Vector2(132, 48)
		b.add_theme_font_size_override("font_size", 12)
		b.text = pname if is_inst else ("⬇ " + pname)
		var th: Texture2D = PawnCatalog.load_thumb(info)
		if th != null:
			b.icon = th
			b.expand_icon = true
			b.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.add_theme_constant_override("icon_max_width", 30)
		var cap_pid: String = pid
		b.pressed.connect(func(): _pick_pawn(cap_pid))
		_pawn_row.add_child(b)
		_pawn_btns[pid] = b

func _rebuild_dice_buttons() -> void:
	if _dice_grid == null:
		return
	for ch in _dice_grid.get_children():
		ch.queue_free()
	_dice_btns.clear()

	var ids: Array = LudoCatalog.list_dice_ids()
	if not ids.has(_dice_id) and not ids.is_empty():
		_dice_id = String(ids[0])

	for did_v in ids:
		var did: String = String(did_v)
		var li: Dictionary = LudoCatalog.get_dice_lock_info(did)
		var unlocked: bool = bool(li.get("unlocked", true))
		var badge: String = String(li.get("badge", ""))
		var ttl: String = "🎲 " + LudoCatalog.get_dice_title(did).to_upper()
		if not unlocked and badge != "":
			ttl = "%s (%s)" % [ttl, badge]
		elif LudoCatalog.is_dlc_dice(did):
			ttl = "★ " + ttl
		var b := _seg_btn(ttl)
		b.custom_minimum_size = Vector2(0, 42)
		b.add_theme_font_size_override("font_size", 12)
		b.clip_text = true
		var cap_id: String = did
		b.pressed.connect(func():
			_dice_id = cap_id
			_refresh_option_buttons()
		)
		_dice_grid.add_child(b)
		_dice_btns[did] = b

func _rebuild_flag_buttons() -> void:
	if _flag_grid == null:
		return
	for ch in _flag_grid.get_children():
		ch.queue_free()
	_flag_btns.clear()

	var ids: Array = LudoCatalog.list_flag_ids()
	if not ids.has(_flag_id) and not ids.is_empty():
		_flag_id = String(ids[0])

	for fid_v in ids:
		var fid: String = String(fid_v)
		var li: Dictionary = LudoCatalog.get_flag_lock_info(fid)
		var unlocked: bool = bool(li.get("unlocked", true))
		var badge: String = String(li.get("badge", ""))
		var ttl: String = "🚩 " + LudoCatalog.get_flag_title(fid).to_upper()
		if not unlocked and badge != "":
			ttl = "%s (%s)" % [ttl, badge]
		elif LudoCatalog.is_dlc_flag(fid):
			ttl = "★ " + ttl
		var b := _seg_btn(ttl)
		b.custom_minimum_size = Vector2(0, 42)
		b.add_theme_font_size_override("font_size", 12)
		b.clip_text = true
		var cap_id: String = fid
		b.pressed.connect(func():
			_flag_id = cap_id
			_refresh_option_buttons()
		)
		_flag_grid.add_child(b)
		_flag_btns[fid] = b

# ---------------------------------------------------------------- AKSI KARAKTER GLB & WARNA
func _scroll_pawn_row(delta: int) -> void:
	if _pawn_scroll == null or _pawn_row == null:
		return
	var max_x: int = maxi(0, int(_pawn_row.size.x - _pawn_scroll.size.x))
	var target: int = clampi(_pawn_scroll.scroll_horizontal + delta, 0, max_x)
	var tw := create_tween()
	tw.tween_property(_pawn_scroll, "scroll_horizontal", target, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _ensure_selected_pawn_visible() -> void:
	if _pawn_scroll == null or _pawn_row == null or not _pawn_btns.has(_pawn_id):
		return
	var btn: Button = _pawn_btns[_pawn_id] as Button
	if btn == null or not is_instance_valid(btn):
		return
	var max_x: int = maxi(0, int(_pawn_row.size.x - _pawn_scroll.size.x))
	var target: int = clampi(int(btn.position.x + btn.size.x * 0.5 - _pawn_scroll.size.x * 0.5), 0, max_x)
	var tw := create_tween()
	tw.tween_property(_pawn_scroll, "scroll_horizontal", target, 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _pick_pawn_step(dir: int) -> void:
	if _pawn_list.is_empty():
		return
	var cur_idx: int = 0
	for i in range(_pawn_list.size()):
		if String((_pawn_list[i] as Dictionary).get("id", "")) == _pawn_id:
			cur_idx = i
			break
	var next_idx: int = (cur_idx + dir + _pawn_list.size()) % _pawn_list.size()
	var next_id: String = String((_pawn_list[next_idx] as Dictionary).get("id", PawnCatalog.DEFAULT_PAWN_ID))
	_pick_pawn(next_id)

func _pick_pawn(pid: String) -> void:
	var info: Dictionary = PawnCatalog.find_pawn(pid)
	var clean_id: String = String(info.get("id", PawnCatalog.DEFAULT_PAWN_ID))
	_pawn_id = clean_id
	if bool(info.get("installed", false)):
		PlayerProfile.set_pawn_id(clean_id)
	else:
		var dlc: Node = get_node_or_null("/root/DlcManager")
		if dlc != null and dlc.has_method("download_package"):
			dlc.download_package(clean_id)
			if _summary_lbl != null:
				_summary_lbl.text = "Mengunduh karakter 3D '%s'..." % String(info.get("name", clean_id))
	_refresh_3d_preview(false)
	_refresh_option_buttons()

func _refresh_3d_preview(force: bool = false) -> void:
	if _preview_pivot == null:
		return
	var pc: int = clampi(int(_state.get("pc", 0)), 0, TeamColors.NAMES.size() - 1)
	var key: String = "%s|%d" % [_pawn_id, pc]
	if not force and key == _preview_last_key:
		return
	_preview_last_key = key

	for ch in _preview_pivot.get_children():
		ch.queue_free()

	var pal: Dictionary = TeamColors.palette(pc)
	var tcol: Color = pal["main"] as Color
	if _preview_pedestal_mat != null:
		_preview_pedestal_mat.emission = tcol

	var res: Dictionary = PawnCatalog.instantiate_pawn(_pawn_id, tcol)
	var node: Node3D = res.get("node", null) as Node3D
	if node != null:
		_preview_pivot.add_child(node)

	var info: Dictionary = PawnCatalog.find_pawn(_pawn_id)
	var pname: String = String(info.get("name", "Buddy Klasik")).to_upper()
	var rar: String = String(info.get("rarity", "COMMON")).to_upper()
	if _rarity_pill != null:
		_rarity_pill.text = rar
		if _rarity_pill is LobbyKit.HexPill:
			var rhp := _rarity_pill as LobbyKit.HexPill
			if rar == "LEGEND":
				rhp.hex_col = GOLD
				rhp.fg_col = Color(0.10, 0.08, 0.02)
			elif rar == "EPIC":
				rhp.hex_col = Color(0.74, 0.30, 0.96)
				rhp.fg_col = Color(1, 1, 1)
			elif rar == "RARE":
				rhp.hex_col = ACCENT
				rhp.fg_col = Color(0.04, 0.10, 0.18)
			else:
				rhp.hex_col = Color(0.24, 0.56, 0.78)
				rhp.fg_col = Color(1, 1, 1)
			rhp.queue_redraw()
	if _stage_pill != null:
		_stage_pill.text = "★ %s · %s" % [pname, TeamColors.color_name(pc).to_upper()]
		if _stage_pill is LobbyKit.HexPill:
			var hp := _stage_pill as LobbyKit.HexPill
			hp.hex_col = pal["main"]
			hp.fg_col = Color(1, 1, 1)
			hp.queue_redraw()

func _pick_color(idx: int) -> void:
	if _net_active():
		var owner: Dictionary = _mabar_color_owner(idx)
		if not owner.is_empty():
			if _summary_lbl != null:
				_summary_lbl.text = "Warna %s sudah dipakai %s — pilih warna lain!" % [TeamColors.color_name(idx).to_upper(), String(owner.get("name", "Pemain"))]
			return
	_state["pc"] = idx
	_state["ec"] = TeamColors.enemy_for(idx)
	if _net_active() and MabarNet.peer_id > 0:
		_mabar_peer_colors[MabarNet.peer_id] = idx
		_sync_peer_color_in_roster(MabarNet.peer_id, idx)
		MabarNet.send_packet({"t": "ludo_color", "color": idx})
	state_changed.emit(_state.duplicate())
	sync_state(_state)

func _on_start_pressed() -> void:
	var li: Dictionary = LudoCatalog.get_lock_info(_board_id)
	if not bool(li.get("unlocked", true)):
		var can_buy: bool = bool(li.get("can_buy", false))
		var buy_id: String = String(li.get("buy_id", ""))
		var rc: Node = get_node_or_null("/root/RankingClient")
		if can_buy and buy_id != "" and rc != null and rc.has_method("buy_cosmetic"):
			rc.call("buy_cosmetic", buy_id)
			if _summary_lbl != null:
				_summary_lbl.text = "Membeli papan DLC %s..." % LudoCatalog.get_board_title(_board_id)
		else:
			if _summary_lbl != null:
				_summary_lbl.text = String(li.get("hint", "Papan DLC ini masih terkunci."))
		return
	var dli: Dictionary = LudoCatalog.get_dice_lock_info(_dice_id)
	if not bool(dli.get("unlocked", true)):
		var can_buy_d: bool = bool(dli.get("can_buy", false))
		var buy_id_d: String = String(dli.get("buy_id", ""))
		var rc2: Node = get_node_or_null("/root/RankingClient")
		if can_buy_d and buy_id_d != "" and rc2 != null and rc2.has_method("buy_cosmetic"):
			rc2.call("buy_cosmetic", buy_id_d)
			if _summary_lbl != null:
				_summary_lbl.text = "Membeli skin dadu DLC %s..." % LudoCatalog.get_dice_title(_dice_id)
		else:
			if _summary_lbl != null:
				_summary_lbl.text = String(dli.get("hint", "Skin dadu DLC ini masih terkunci."))
		return
	var fli: Dictionary = LudoCatalog.get_flag_lock_info(_flag_id)
	if not bool(fli.get("unlocked", true)):
		var can_buy_f: bool = bool(fli.get("can_buy", false))
		var buy_id_f: String = String(fli.get("buy_id", ""))
		var rc3: Node = get_node_or_null("/root/RankingClient")
		if can_buy_f and buy_id_f != "" and rc3 != null and rc3.has_method("buy_cosmetic"):
			rc3.call("buy_cosmetic", buy_id_f)
			if _summary_lbl != null:
				_summary_lbl.text = "Membeli bendera DLC %s..." % LudoCatalog.get_flag_title(_flag_id)
		else:
			if _summary_lbl != null:
				_summary_lbl.text = String(fli.get("hint", "Bendera markas ini masih terkunci."))
		return

	# Bila tab mode = online tetapi belum masuk room, langsung jalankan Quick Match
	if _play_mode == "online" and not _net_active():
		_start_quick_match()
		return

	var pinfo: Dictionary = PawnCatalog.find_pawn(_pawn_id)
	if bool(pinfo.get("installed", false)):
		PlayerProfile.set_pawn_id(_pawn_id)

	var opts: Dictionary = {
		"player_count": _player_count,
		"pawns_per_player": _pawns_per_player,
		"board_id": _board_id,
		"dice_id": _dice_id,
		"flag_id": _flag_id,
		"pawn_id": _pawn_id,
	}
	opts["dice_seed"] = absi(randi()) | 1
	if _net_active():
		if not MabarNet.is_host:
			if _summary_lbl != null:
				_summary_lbl.text = "Menunggu host memulai pertandingan..."
			return
		if LudoMabarScript.too_many(MabarNet.peers, _player_count):
			if _summary_lbl != null:
				_summary_lbl.text = "Pemain di room melebihi format ini — pilih 4 PEMAIN."
			return
		var teams: Dictionary = LudoMabarScript.assign_teams(MabarNet.peers, _player_count)
		var host_team: int = int(teams.get(MabarNet.peer_id, int(_state.get("pc", 0))))
		var peer_names: Dictionary = {}
		for p in MabarNet.peers:
			if p is Dictionary:
				peer_names[int(p.get("peerId", 0))] = String(p.get("name", "Player"))
		var match_token: String = "%s-%d" % [MabarNet.room_code if MabarNet.room_code != "" else "LUDO", Time.get_ticks_msec()]
		opts["mabar"] = {
			"peers": teams,
			"peer_names": peer_names,
			"host_peer": MabarNet.peer_id,
			"host_team": host_team,
			"match_token": match_token,
		}
		MabarNet.send_start(opts)
		return
	start_mode_requested.emit("ludo", opts)

# ---------------------------------------------------------------- SINKRON TAMPILAN
func sync_state(st: Dictionary) -> void:
	_state = st.duplicate()
	var incoming_board: String = String(_state.get("ludo_board", _state.get("map", ""))).strip_edges()
	if incoming_board != "":
		_board_id = incoming_board
		_state["map"] = incoming_board
		_state["ludo_board"] = incoming_board
	var pc: int = clampi(int(_state.get("pc", 0)), 0, TeamColors.NAMES.size() - 1)
	var pal: Dictionary = TeamColors.palette(pc)

	if _stage_frame != null:
		_stage_frame.set_frame_color(pal["glow"], 0.50)
	if _team_title != null:
		_team_title.add_theme_color_override("font_color", Color(pal["glow"]).lightened(0.6))

	_refresh_3d_preview(false)
	_refresh_color_swatches()
	_refresh_option_buttons()

func _style_opt(b: Button, active: bool, col: Color) -> void:
	LobbyKit.style_segment(b, active, col)

func _refresh_option_buttons() -> void:
	if _net_active():
		_play_mode = "online"
	for k in _mode_btns.keys():
		var m_col: Color = Color(0.14, 0.72, 0.48) if String(k) == "offline" else Color(0.10, 0.68, 0.96)
		_style_opt(_mode_btns[k] as Button, String(k) == _play_mode, m_col)
	if _count_btns.has(4):
		(_count_btns[4] as Button).text = "4P · ONLINE" if _play_mode == "online" else "4P · vs 3 AI"
	if _ai_row != null:
		_ai_row.visible = (_play_mode == "offline")
	if _online_box != null:
		_online_box.visible = (_play_mode == "online")
	_refresh_online_inline_panel()

	for k in _count_btns.keys():
		_style_opt(_count_btns[k] as Button, int(k) == _player_count, Color(0.12, 0.56, 0.88))
	for k in _format_btns.keys():
		_style_opt(_format_btns[k] as Button, int(k) == _pawns_per_player, Color(0.14, 0.68, 0.42))
	for k in _pawn_btns.keys():
		_style_opt(_pawn_btns[k] as Button, String(k) == _pawn_id, ACCENT)
	for k in _dice_btns.keys():
		_style_opt(_dice_btns[k] as Button, String(k) == _dice_id, Color(0.56, 0.24, 0.84))
	for k in _flag_btns.keys():
		_style_opt(_flag_btns[k] as Button, String(k) == _flag_id, Color(0.86, 0.34, 0.16))
	var d_cur: String = String(_state.get("diff", "normal"))
	for k in _diff_btns.keys():
		_style_opt(_diff_btns[k] as Button, String(k) == d_cur, UiTheme.COL_GOLD)

	if _pawn_idx_lbl != null:
		var p_idx: int = 0
		for i in range(_pawn_list.size()):
			if String((_pawn_list[i] as Dictionary).get("id", "")) == _pawn_id:
				p_idx = i
				break
		_pawn_idx_lbl.text = "%d / %d" % [p_idx + 1, maxi(1, _pawn_list.size())]
	call_deferred("_ensure_selected_pawn_visible")

	var li: Dictionary = LudoCatalog.get_lock_info(_board_id)
	var unlocked: bool = bool(li.get("unlocked", true))

	if _board_title_lbl != null:
		var ttl: String = LudoCatalog.get_board_title(_board_id).to_upper()
		var badge: String = String(li.get("badge", ""))
		if not unlocked and badge != "":
			ttl = "%s (%s)" % [ttl, badge]
		elif LudoCatalog.is_dlc_board(_board_id):
			ttl = "★ " + ttl
		_board_title_lbl.text = ttl
	if _board_sub_lbl != null:
		_board_sub_lbl.text = _board_blurb(_board_id)
	if _board_idx_lbl != null:
		_board_idx_lbl.text = "%d / %d" % [maxi(0, _board_ids.find(_board_id)) + 1, maxi(1, _board_ids.size())]

	var dli: Dictionary = LudoCatalog.get_dice_lock_info(_dice_id)
	var d_unlocked: bool = bool(dli.get("unlocked", true))
	var fli: Dictionary = LudoCatalog.get_flag_lock_info(_flag_id)
	var f_unlocked: bool = bool(fli.get("unlocked", true))
	if _start_btn != null:
		if not unlocked:
			_start_btn.text = ("BUKA PAPAN (%d VP)" % int(li.get("cost_vp", 0))) if bool(li.get("can_buy", false)) else ("TERKUNCI (%s)" % String(li.get("badge", "DLC")))
		elif not d_unlocked:
			_start_btn.text = ("BUKA DADU (%d VP)" % int(dli.get("cost_vp", 0))) if bool(dli.get("can_buy", false)) else ("DADU (%s)" % String(dli.get("badge", "DLC")))
		elif not f_unlocked:
			_start_btn.text = ("BUKA BENDERA (%d VP)" % int(fli.get("cost_vp", 0))) if bool(fli.get("can_buy", false)) else ("BENDERA (%s)" % String(fli.get("badge", "BP/DLC")))
		else:
			_start_btn.text = START_TXT
		_start_btn.queue_redraw()
	_refresh_mabar_start(unlocked and d_unlocked and f_unlocked)
	if _summary_lbl != null:
		if not unlocked:
			_summary_lbl.text = String(li.get("hint", "Papan DLC terkunci"))
		elif not d_unlocked:
			_summary_lbl.text = String(dli.get("hint", "Skin dadu DLC terkunci"))
		elif not f_unlocked:
			_summary_lbl.text = String(fli.get("hint", "Bendera markas terkunci (DLC / Battle Pass)"))
		else:
			var p_nm: String = String(PawnCatalog.find_pawn(_pawn_id).get("name", "Buddy Klasik"))
			_summary_lbl.text = "%dP · %d Pion · %s · %s · %s" % [
				_player_count,
				_pawns_per_player,
				p_nm,
				LudoCatalog.get_dice_title(_dice_id),
				LudoCatalog.get_board_title(_board_id),
			]

# ---------------------------------------------------------------- ONLINE INLINE PANEL
func _build_online_inline_panel() -> PanelContainer:
	var box := PanelContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_stylebox_override("panel", LobbyKit.box(Color(0.04, 0.11, 0.24, 0.92), 14, ACCENT, 2, 10, 8))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	box.add_child(vb)

	_online_idle_box = VBoxContainer.new()
	_online_idle_box.add_theme_constant_override("separation", 8)
	vb.add_child(_online_idle_box)

	var top_acts := HBoxContainer.new()
	top_acts.add_theme_constant_override("separation", 6)
	_online_idle_box.add_child(top_acts)

	var create_b := LobbyKit.hex_btn("★ BUAT ROOM", Color(0.14, 0.72, 0.44), 13, Vector2(0, 38))
	create_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_b.pressed.connect(_on_inline_create_room)
	top_acts.add_child(create_b)

	var qm_b := LobbyKit.hex_btn("🔎 CARI LAWAN", ACCENT, 13, Vector2(0, 38))
	qm_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	qm_b.pressed.connect(_start_quick_match)
	top_acts.add_child(qm_b)

	var list_b := LobbyKit.hex_btn("📋 ROOM", GOLD, 13, Vector2(96, 38))
	list_b.pressed.connect(_toggle_mabar)
	top_acts.add_child(list_b)

	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 6)
	_online_idle_box.add_child(join_row)

	_online_code_in = LineEdit.new()
	_online_code_in.placeholder_text = "Masukkan kode room teman..."
	_online_code_in.max_length = 8
	_online_code_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_online_code_in.custom_minimum_size = Vector2(0, 36)
	_online_code_in.add_theme_font_size_override("font_size", 14)
	LobbyKit.style_input(_online_code_in, LobbyKit.NEON)
	_online_code_in.text_changed.connect(func(t: String):
		var clean: String = MabarNet.digits_only(t)
		if clean != t and _online_code_in != null:
			_online_code_in.text = clean
			_online_code_in.caret_column = clean.length()
	)
	join_row.add_child(_online_code_in)

	var join_b := LobbyKit.hex_btn("GABUNG »", Color(0.16, 0.62, 0.96), 13, Vector2(110, 36))
	join_b.pressed.connect(_on_inline_join_room)
	join_row.add_child(join_b)

	_online_status_lbl = UiTheme.label("Pilih Buat Room, Cari Lawan otomatis, atau masukkan kode teman.", 11, Color(0.74, 0.90, 1.0), 2)
	_online_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_online_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_online_idle_box.add_child(_online_status_lbl)

	_online_room_box = VBoxContainer.new()
	_online_room_box.visible = false
	_online_room_box.add_theme_constant_override("separation", 6)
	vb.add_child(_online_room_box)

	var r_top := HBoxContainer.new()
	r_top.add_theme_constant_override("separation", 6)
	_online_room_box.add_child(r_top)

	_online_room_title = UiTheme.label("● ROOM ------ · 1/4 PEMAIN", 13, GOLD, 3)
	_online_room_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_online_room_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r_top.add_child(_online_room_title)

	var copy_b := LobbyKit.hex_btn("SALIN", ACCENT, 12, Vector2(74, 32))
	copy_b.pressed.connect(func():
		if MabarNet.room_code != "":
			DisplayServer.clipboard_set(MabarNet.room_code)
			if _summary_lbl != null:
				_summary_lbl.text = "Kode room %s disalin! Bagikan ke teman." % MabarNet.room_code
	)
	r_top.add_child(copy_b)

	var leave_b := LobbyKit.hex_btn("KELUAR", Color(0.90, 0.28, 0.30), 12, Vector2(82, 32))
	leave_b.pressed.connect(func():
		_quick_matching = false
		MabarNet.disconnect_room()
		_refresh_option_buttons()
	)
	r_top.add_child(leave_b)

	_online_roster_lbl = UiTheme.label("Menunggu pemain bergabung...", 12, Color(0.84, 0.96, 1.0), 2)
	_online_roster_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_online_roster_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_online_room_box.add_child(_online_roster_lbl)

	return box

func _set_play_mode(mode_id: String) -> void:
	var target: String = "online" if mode_id == "online" else "offline"
	if target == _play_mode:
		return
	_play_mode = target
	_quick_matching = false
	if _play_mode == "offline" and _net_active():
		MabarNet.disconnect_room()
	_refresh_option_buttons()

func _on_inline_create_room() -> void:
	_quick_matching = false
	var code: String = MabarNet.generate_room_code()
	if _online_status_lbl != null:
		_online_status_lbl.text = "Membuat room %s..." % code
	MabarNet.connect_room(code, MabarNet.player_name, int(_state.get("pc", 0)), false, _board_id, "normal", "coop", "ludo")

func _on_inline_join_room() -> void:
	_quick_matching = false
	var code: String = MabarNet.digits_only(_online_code_in.text if _online_code_in != null else "")
	if not MabarNet.is_valid_room_code(code):
		if _online_status_lbl != null:
			_online_status_lbl.text = "Kode room belum valid (minimal 4 angka)."
		return
	if _online_status_lbl != null:
		_online_status_lbl.text = "Menghubungkan ke room %s..." % code
	MabarNet.connect_room(code, MabarNet.player_name, int(_state.get("pc", 0)), false, _board_id, "normal", "coop", "ludo")

func _start_quick_match() -> void:
	if _net_active():
		return
	_play_mode = "online"
	_quick_matching = true
	if _online_status_lbl != null:
		_online_status_lbl.text = "Mencari lawan Ludo online..."
	_refresh_option_buttons()
	MabarNet.fetch_open_rooms()

func _on_open_rooms_loaded(rooms: Array) -> void:
	if not _quick_matching or _net_active():
		return
	_quick_matching = false
	var pick_code: String = ""
	for r in rooms:
		if not (r is Dictionary):
			continue
		if String(r.get("mode", "")) != "ludo":
			continue
		if bool(r.get("inMatch", false)):
			continue
		var cur_p: int = int(r.get("players", 0))
		var max_p: int = int(r.get("maxPlayers", 4))
		if cur_p > 0 and cur_p < mini(_player_count, max_p):
			pick_code = String(r.get("code", "")).strip_edges()
			break
	if pick_code != "":
		if _online_status_lbl != null:
			_online_status_lbl.text = "Lawan ditemukan! Masuk ke room %s..." % pick_code
		MabarNet.connect_room(pick_code, MabarNet.player_name, int(_state.get("pc", 0)), false, _board_id, "normal", "coop", "ludo")
	else:
		var new_code: String = MabarNet.generate_room_code()
		if _online_status_lbl != null:
			_online_status_lbl.text = "Belum ada room terbuka — membuat room %s..." % new_code
		MabarNet.connect_room(new_code, MabarNet.player_name, int(_state.get("pc", 0)), false, _board_id, "normal", "coop", "ludo")
	_refresh_option_buttons()

func _refresh_online_inline_panel() -> void:
	if _online_idle_box == null or _online_room_box == null:
		return
	var in_room: bool = _net_active()
	_online_idle_box.visible = not in_room
	_online_room_box.visible = in_room
	if not in_room:
		return
	var peers: Array = MabarNet.peers
	if _online_room_title != null:
		var role_tag: String = "HOST" if MabarNet.is_host else "TAMU"
		_online_room_title.text = "● ROOM %s (%s) · %d/%d PEMAIN" % [MabarNet.room_code, role_tag, maxi(1, peers.size()), _player_count]
	if _online_roster_lbl != null:
		var teams: Dictionary = LudoMabarScript.assign_teams(peers, _player_count)
		var parts: Array = []
		for p_item in peers:
			if not (p_item is Dictionary):
				continue
			var pid: int = int(p_item.get("peerId", 0))
			var nm: String = String(p_item.get("name", "Player"))
			var me: String = "★ " if pid == MabarNet.peer_id else "● "
			var tm: int = int(teams.get(pid, -1))
			var col_nm: String = TeamColors.short_name(tm).to_upper() if tm >= 0 else "?"
			parts.append("%s%s (%s)" % [me, nm, col_nm])
		_online_roster_lbl.text = ", ".join(parts) if not parts.is_empty() else "Terhubung ke room %s" % MabarNet.room_code

# ---------------------------------------------------------------- MABAR (ONLINE)
func _net_active() -> bool:
	return MabarNet.is_online() and MabarNet.room_mode == "ludo" and not MabarNet.is_spectator

func _toggle_mabar() -> void:
	if _mabar_modal == null:
		_mabar_modal = LudoMabarScript.new()
		add_child(_mabar_modal)
	if _mabar_modal.visible:
		_mabar_modal.close()
		return
	_mabar_modal.open(int(_state.get("pc", 0)), _board_id, _player_count)

func _refresh_mabar_start(all_unlocked: bool) -> void:
	if _mabar_btn != null:
		if _net_active():
			_mabar_btn.text = "● %s" % MabarNet.room_code
		else:
			_mabar_btn.text = "◈ MABAR"
	if _start_btn == null or not all_unlocked:
		return
	if _net_active():
		if MabarNet.is_host:
			_start_btn.text = "START MABAR (%d/%d) »" % [maxi(1, MabarNet.peers.size()), _player_count]
			_start_btn.disabled = false
		else:
			_start_btn.text = "MENUNGGU HOST MULAI..."
			_start_btn.disabled = true
	elif _play_mode == "online":
		_start_btn.text = "MENCARI LAWAN..." if _quick_matching else "CARI LAWAN ONLINE »"
		_start_btn.disabled = _quick_matching
	else:
		_start_btn.disabled = false
	_start_btn.queue_redraw()

func _sync_peer_color_in_roster(pid: int, col: int) -> void:
	for p in MabarNet.peers:
		if p is Dictionary and int(p.get("peerId", 0)) == pid:
			p["color"] = col

func _mabar_color_owner(color_idx: int) -> Dictionary:
	if not _net_active():
		return {}
	for p in MabarNet.peers:
		if not (p is Dictionary):
			continue
		var pid: int = int(p.get("peerId", 0))
		if pid <= 0 or pid == MabarNet.peer_id:
			continue
		var pcol: int = int(_mabar_peer_colors.get(pid, int(p.get("color", 0))))
		if pcol == color_idx:
			return {"peer_id": pid, "name": String(p.get("name", "Pemain"))}
	return {}

func _first_available_mabar_color() -> int:
	for c in range(TeamColors.NAMES.size()):
		if _mabar_color_owner(c).is_empty():
			return c
	return int(_state.get("pc", 0))

func _refresh_color_swatches() -> void:
	var pc: int = clampi(int(_state.get("pc", 0)), 0, TeamColors.NAMES.size() - 1)
	var online: bool = _net_active()
	for k in _swatches.keys():
		var idx: int = int(k)
		var b: Button = _swatches[k] as Button
		var ip: Dictionary = TeamColors.palette(idx)
		var base_lbl: String = TeamColors.short_name(idx).to_upper()
		if online:
			var owner: Dictionary = _mabar_color_owner(idx)
			if not owner.is_empty():
				var oname: String = String(owner.get("name", "Pemain")).substr(0, 9)
				b.disabled = true
				b.modulate = Color(0.58, 0.60, 0.68, 0.78)
				LobbyKit.style_swatch(b, ip["main"], false, "%s\n🔒 %s" % [base_lbl, oname])
			else:
				b.disabled = false
				b.modulate = Color(1, 1, 1, 1)
				LobbyKit.style_swatch(b, ip["main"], idx == pc, ("%s ★" % base_lbl) if idx == pc else base_lbl)
		else:
			b.disabled = false
			b.modulate = Color(1, 1, 1, 1)
			LobbyKit.style_swatch(b, ip["main"], idx == pc, base_lbl)

func _on_mabar_changed(_txt: String, connected: bool) -> void:
	if not connected:
		_mabar_peer_colors.clear()
	_refresh_color_swatches()
	_refresh_option_buttons()

func _on_mabar_roster(peers: Array, _specs: int) -> void:
	if not _net_active():
		_mabar_peer_colors.clear()
		_refresh_color_swatches()
		_refresh_option_buttons()
		return
	var alive: Dictionary = {}
	for p in peers:
		if not (p is Dictionary):
			continue
		var pid: int = int(p.get("peerId", 0))
		if pid <= 0:
			continue
		alive[pid] = true
		if not _mabar_peer_colors.has(pid):
			_mabar_peer_colors[pid] = clampi(int(p.get("color", 0)), 0, 3)
		else:
			p["color"] = int(_mabar_peer_colors[pid])
	for old_pid in _mabar_peer_colors.keys():
		if not alive.has(int(old_pid)):
			_mabar_peer_colors.erase(old_pid)

	var my_pc: int = clampi(int(_state.get("pc", 0)), 0, 3)
	var conflict: Dictionary = _mabar_color_owner(my_pc)
	if not conflict.is_empty():
		var avail: int = _first_available_mabar_color()
		if avail != my_pc:
			_state["pc"] = avail
			_state["ec"] = TeamColors.enemy_for(avail)
			my_pc = avail
			state_changed.emit(_state.duplicate())
	if MabarNet.peer_id > 0:
		_mabar_peer_colors[MabarNet.peer_id] = my_pc
		_sync_peer_color_in_roster(MabarNet.peer_id, my_pc)
		MabarNet.send_packet({"t": "ludo_color", "color": my_pc})
	sync_state(_state)

func _on_mabar_packet(pkt: Dictionary) -> void:
	if not _net_active():
		return
	if String(pkt.get("t", "")) != "ludo_color":
		return
	var from_pid: int = int(pkt.get("from", 0))
	var col: int = clampi(int(pkt.get("color", 0)), 0, 3)
	if from_pid <= 0:
		return
	_mabar_peer_colors[from_pid] = col
	_sync_peer_color_in_roster(from_pid, col)
	if from_pid != MabarNet.peer_id and col == int(_state.get("pc", 0)) and MabarNet.peer_id > from_pid:
		var avail: int = _first_available_mabar_color()
		if avail != col:
			_pick_color(avail)
			return
	_refresh_color_swatches()

func _on_mabar_match_started(opts: Dictionary) -> void:
	if MabarNet.room_mode != "ludo" or MabarNet.is_spectator:
		return
	var o: Dictionary = opts.duplicate(true)
	var mb: Dictionary = {}
	if o.get("mabar") is Dictionary:
		mb = o["mabar"]
	mb["net_role"] = "host" if MabarNet.is_host else "guest"
	mb["my_peer"] = MabarNet.peer_id
	o["mabar"] = mb
	if _mabar_modal != null:
		_mabar_modal.visible = false
	start_mode_requested.emit("ludo", o)

func _board_blurb(board_id: String) -> String:
	var d: Dictionary = LudoCatalog.load_board(board_id)
	var rules: Dictionary = d.get("rules", {}) as Dictionary
	var blurb: String = String(rules.get("blurb", "")).strip_edges()
	if blurb != "":
		return blurb
	return LudoCatalog.get_board_subtitle(board_id)
