extends VBoxContainer
# SeasonProgressPage.gd — Halaman Road to Raja / Season & Pangkat bergaya ToonKit Modern Sapphire-Blue:
# - Header: tombol KEMBALI, plakat judul SEASON & PANGKAT, pil Season + VP, & tombol SYNC (Ranking + DLC Studio)
# - Kolom Kiri: ToonPanel Pangkat Aktif (emblem, tier, PTS, progress bar, kartu akun, 4 statistik)
# - Kolom Kanan Atas: ToonPanel Jalur Tembusan Rank (6 tier interaktif)
# - Kolom Kanan Bawah: ToonPanel Deskripsi Rank (kiri: showcase pangkat; kanan: 4 kotak Gift compact Avatar, Pion, Bendera, Dadu)

const UiTheme = preload("res://scripts/UiTheme.gd")
const ToonStyle = preload("res://scripts/ToonStyle.gd")
const ToonKit = preload("res://scripts/ToonKit.gd")
const EsportsStyle = preload("res://scripts/EsportsStyle.gd")
const CyberPageKit = preload("res://scripts/CyberPageKit.gd")
const PlayerProfile = preload("res://scripts/PlayerProfile.gd")
const AvatarCatalog = preload("res://scripts/AvatarCatalog.gd")
const PawnCatalog = preload("res://scripts/PawnCatalog.gd")
const LudoCatalog = preload("res://modes/ludo/LudoCatalog.gd")

const CYAN: Color = Color(0.28, 0.86, 1.00)
const GOLD: Color = ToonStyle.GOLD
const EMERALD: Color = Color(0.20, 0.90, 0.54)
const VIOLET: Color = Color(0.78, 0.48, 1.00)
const AMBER: Color = Color(1.00, 0.64, 0.18)
const TEXT_SOFT: Color = ToonStyle.TEXT_SOFT

signal back_requested

var _season_pill: ToonKit.ToonPill = null
var _vp_pill_lbl: Label = null
var _hero_emblem_ring: PanelContainer = null
var _hero_emblem_tex: TextureRect = null
var _hero_stars_lbl: Label = null
var _hero_tier_lbl: Label = null
var _hero_rp_lbl: Label = null
var _hero_bar: ProgressBar = null
var _next_lbl: Label = null
var _acct_avatar_ring: PanelContainer = null
var _acct_avatar_tex: TextureRect = null
var _acct_name_lbl: Label = null
var _acct_status_lbl: Label = null
var _stat_wins: Label = null
var _stat_matches: Label = null
var _stat_wr: Label = null
var _stat_streak: Label = null
var _ladder_row: HBoxContainer = null
var _sub_panel: ToonKit.ToonPanel = null
var _sub_hdr_pill: ToonKit.ToonPill = null
var _sync_mode_pill: ToonKit.ToonPill = null
var _sub_row: HBoxContainer = null
var _countdown_timer: Timer = null

var _selected_major_idx: int = -1
var _cached_rp: int = 0
var _cached_tier: String = "Prajurit"

const MAJOR_TIER_STYLE: Array = [
	{"key": "Prajurit",   "title": "PRAJURIT",   "stars": 1, "col": Color(0.56, 0.84, 1.00)},
	{"key": "Ksatria",    "title": "KSATRIA",    "stars": 2, "col": Color(1.00, 0.78, 0.24)},
	{"key": "Tumenggung", "title": "TUMENGGUNG", "stars": 3, "col": Color(0.24, 0.90, 1.00)},
	{"key": "Adipati",    "title": "ADIPATI",    "stars": 4, "col": Color(0.26, 0.92, 0.60)},
	{"key": "Patih",      "title": "PATIH",      "stars": 5, "col": Color(0.80, 0.48, 1.00)},
	{"key": "Raja",       "title": "RAJA",       "stars": 6, "col": Color(1.00, 0.40, 0.34)},
]

func _major_tiers() -> Array:
	var mins: Array = RankTiers.mins()
	var out: Array = []
	for i in range(MAJOR_TIER_STYLE.size()):
		var td: Dictionary = (MAJOR_TIER_STYLE[i] as Dictionary).duplicate()
		td["sub_mins"] = [int(mins[i])]
		td["cap"] = int(mins[i + 1]) if i + 1 < mins.size() else int(mins[i])
		out.append(td)
	return out

func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_connect_clients()
	_build_ui()
	refresh()

func _connect_clients() -> void:
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc != null and rc.has_signal("leaderboard_loaded") and not rc.leaderboard_loaded.is_connected(_on_synced):
		rc.leaderboard_loaded.connect(_on_synced)
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and dlc.has_signal("dlc_updated") and not dlc.dlc_updated.is_connected(_on_dlc_updated):
		dlc.dlc_updated.connect(_on_dlc_updated)

func _on_synced(_ok: bool, _data: Dictionary) -> void:
	_render_state(false)

func _on_dlc_updated() -> void:
	_render_ladder_and_subs()

func _make_bar(bar_h: float, fill_col: Color) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.min_value = 0.0
	pb.max_value = 100.0
	pb.value = 0.0
	pb.custom_minimum_size = Vector2(0, bar_h)
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	EsportsStyle.style_progress_bar(pb, fill_col, int(bar_h * 0.5))
	return pb

func _make_stat_tile(title_txt: String, accent: Color) -> Dictionary:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override("panel", EsportsStyle.card_box(accent, false, false, 10, 6.0))
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 1)
	tile.add_child(vb)
	var k_l := UiTheme.label(title_txt.to_upper(), 10, EsportsStyle.TEXT_MUTED, 1)
	vb.add_child(k_l)
	var v_l := UiTheme.label("0", 16, accent.lightened(0.18), 2)
	vb.add_child(v_l)
	return {"panel": tile, "val": v_l}

func _build_ui() -> void:
	var outer := MarginContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("margin_left", 16)
	outer.add_theme_constant_override("margin_right", 16)
	outer.add_theme_constant_override("margin_top", 10)
	outer.add_theme_constant_override("margin_bottom", 12)
	add_child(outer)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 10)
	outer.add_child(root_vb)

	# 1. HEADER PRO ESPORTS
	var head_panel := PanelContainer.new()
	head_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_panel.add_theme_stylebox_override("panel", EsportsStyle.header_bar_box(EsportsStyle.GOLD))
	root_vb.add_child(head_panel)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head_panel.add_child(head)

	var back_b := Button.new()
	back_b.text = "← KEMBALI"
	back_b.custom_minimum_size = Vector2(126, 42)
	EsportsStyle.style_btn(back_b, "dark", 14, 10)
	back_b.pressed.connect(func(): back_requested.emit())
	head.add_child(back_b)

	var title_wrap := CenterContainer.new()
	title_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var phb := HBoxContainer.new()
	phb.alignment = BoxContainer.ALIGNMENT_CENTER
	phb.add_theme_constant_override("separation", 10)
	if ResourceLoader.exists("res://assets/ui/toon/icon_bp_crown.png"):
		var tr := TextureRect.new()
		tr.texture = load("res://assets/ui/toon/icon_bp_crown.png") as Texture2D
		tr.custom_minimum_size = Vector2(26, 26)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		phb.add_child(tr)
	var ttl_l := UiTheme.label("SEASON & RANK DIVISION", 20, EsportsStyle.TEXT_PRIMARY, 2)
	phb.add_child(ttl_l)
	var tag_pill := ToonKit.ToonPill.new("ROAD TO RAJA", EsportsStyle.GOLD, Color(0.12, 0.07, 0.01), 10)
	phb.add_child(tag_pill)
	title_wrap.add_child(phb)
	head.add_child(title_wrap)

	var right_hb := HBoxContainer.new()
	right_hb.add_theme_constant_override("separation", 8)
	right_hb.alignment = BoxContainer.ALIGNMENT_END
	head.add_child(right_hb)

	_season_pill = ToonKit.ToonPill.new("S1-2026", EsportsStyle.SURFACE_ALT, EsportsStyle.CYAN, 11)
	right_hb.add_child(_season_pill)

	var vp_pill_pair: Array = ToonKit.wallet_pill("vp", 14)
	_vp_pill_lbl = vp_pill_pair[1] as Label
	right_hb.add_child(vp_pill_pair[0] as Control)

	var sync_b := Button.new()
	sync_b.text = "SYNC"
	sync_b.custom_minimum_size = Vector2(92, 42)
	EsportsStyle.style_btn(sync_b, "gold", 14, 10)
	sync_b.pressed.connect(func():
		var rc: Node = get_node_or_null("/root/RankingClient")
		if rc != null:
			if rc.has_method("flush_queue"):
				rc.flush_queue()
			if rc.has_method("fetch_leaderboard"):
				rc.fetch_leaderboard(25)
		var dlc: Node = get_node_or_null("/root/DlcManager")
		if dlc != null and dlc.has_method("refresh_now"):
			dlc.call("refresh_now")
	)
	right_hb.add_child(sync_b)

	_countdown_timer = Timer.new()
	_countdown_timer.wait_time = 30.0
	_countdown_timer.autostart = true
	_countdown_timer.timeout.connect(_update_season_pill)
	add_child(_countdown_timer)

	# 2. MAIN 2-COLUMN BODY
	var body := HBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root_vb.add_child(body)

	# --- Kolom Kiri: Esports Player Card Pangkat Aktif ---
	var hero_panel := ToonKit.ToonPanel.new("PANGKAT AKTIF")
	hero_panel.add_theme_stylebox_override("panel", EsportsStyle.panel_box(EsportsStyle.GOLD, 12, 12.0))
	hero_panel.custom_minimum_size = Vector2(304, 0)
	hero_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hero_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(hero_panel)

	var hero_vb: VBoxContainer = hero_panel.body
	hero_vb.add_theme_constant_override("separation", 6)

	var emb_center := CenterContainer.new()
	emb_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_vb.add_child(emb_center)

	_hero_emblem_ring = PanelContainer.new()
	_hero_emblem_ring.custom_minimum_size = Vector2(122, 122)
	_hero_emblem_ring.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_DEEP, 61, GOLD, 3, 5, 6), 10.0, 10.0, 10.0, 10.0))
	emb_center.add_child(_hero_emblem_ring)

	_hero_emblem_tex = TextureRect.new()
	_hero_emblem_tex.custom_minimum_size = Vector2(96, 96)
	_hero_emblem_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_emblem_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_emblem_tex.texture = CyberPageKit.rank_texture(0)
	_hero_emblem_ring.add_child(_hero_emblem_tex)

	_hero_stars_lbl = UiTheme.label("TIER 1 / 6", 11, GOLD, 2)
	hero_vb.add_child(_hero_stars_lbl)

	_hero_tier_lbl = UiTheme.label("PRAJURIT", 22, Color(1.0, 1.0, 1.0), 4)
	hero_vb.add_child(_hero_tier_lbl)

	_hero_rp_lbl = UiTheme.label("0 PTS  |  Lv. 1", 13, TEXT_SOFT, 2)
	hero_vb.add_child(_hero_rp_lbl)

	_hero_bar = _make_bar(13.0, GOLD)
	hero_vb.add_child(_hero_bar)

	_next_lbl = UiTheme.label("Menuju Ksatria...", 11, Color(0.84, 1.0, 0.88), 2)
	_next_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_vb.add_child(_next_lbl)

	var spacer_top := Control.new()
	spacer_top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero_vb.add_child(spacer_top)

	# Kartu Identitas Akun Pemain
	var acct_card := PanelContainer.new()
	acct_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acct_card.add_theme_stylebox_override("panel", EsportsStyle.card_box(EsportsStyle.CYAN, false, false, 10, 8.0))
	hero_vb.add_child(acct_card)

	var acct_hb := HBoxContainer.new()
	acct_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acct_hb.add_theme_constant_override("separation", 10)
	acct_card.add_child(acct_hb)

	_acct_avatar_ring = PanelContainer.new()
	_acct_avatar_ring.custom_minimum_size = Vector2(44, 44)
	_acct_avatar_ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_acct_avatar_ring.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_acct_avatar_ring.add_theme_stylebox_override("panel", ToonStyle.sbox(ToonStyle.INK_BLUE, 22, GOLD, 2, 2, 2))
	acct_hb.add_child(_acct_avatar_ring)

	_acct_avatar_tex = TextureRect.new()
	_acct_avatar_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_acct_avatar_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_acct_avatar_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_acct_avatar_ring.add_child(_acct_avatar_tex)

	var acct_info := VBoxContainer.new()
	acct_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acct_info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	acct_info.add_theme_constant_override("separation", 2)
	acct_hb.add_child(acct_info)

	_acct_name_lbl = UiTheme.label("Pemain", 14, Color(1.0, 1.0, 1.0), 2)
	_acct_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_acct_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	acct_info.add_child(_acct_name_lbl)

	_acct_status_lbl = UiTheme.label("Mode Tamu - Lv. 1", 11, TEXT_SOFT, 1)
	_acct_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_acct_status_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	acct_info.add_child(_acct_status_lbl)

	var stat_grid := GridContainer.new()
	stat_grid.columns = 2
	stat_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_grid.add_theme_constant_override("h_separation", 8)
	stat_grid.add_theme_constant_override("v_separation", 8)
	hero_vb.add_child(stat_grid)

	var t_wins: Dictionary = _make_stat_tile("Kemenangan", GOLD)
	var t_matches: Dictionary = _make_stat_tile("Match", CYAN)
	var t_wr: Dictionary = _make_stat_tile("Winrate", EMERALD)
	var t_streak: Dictionary = _make_stat_tile("Win Streak", VIOLET)
	_stat_wins = t_wins["val"] as Label
	_stat_matches = t_matches["val"] as Label
	_stat_wr = t_wr["val"] as Label
	_stat_streak = t_streak["val"] as Label
	stat_grid.add_child(t_wins["panel"] as Control)
	stat_grid.add_child(t_matches["panel"] as Control)
	stat_grid.add_child(t_wr["panel"] as Control)
	stat_grid.add_child(t_streak["panel"] as Control)

	# --- Kolom Kanan: JALUR TEMBUSAN RANK + DESKRIPSI RANK & 4 KOTAK GIFT COMPACT ---
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 10)
	body.add_child(right_vb)

	# Kanan Atas: Panel JALUR TEMBUSAN RANK
	var track_panel := ToonKit.ToonPanel.new("JALUR TEMBUSAN RANK")
	track_panel.add_theme_stylebox_override("panel", EsportsStyle.panel_box(EsportsStyle.CYAN, 12, 12.0))
	track_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right_vb.add_child(track_panel)

	_ladder_row = HBoxContainer.new()
	_ladder_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ladder_row.add_theme_constant_override("separation", 8)
	track_panel.body.add_child(_ladder_row)

	# Kanan Bawah: Panel DESKRIPSI RANK + 4 KOTAK HADIAH COMPACT
	_sub_panel = ToonKit.ToonPanel.new("DESKRIPSI RANK")
	_sub_panel.add_theme_stylebox_override("panel", EsportsStyle.panel_box(EsportsStyle.MAGENTA, 12, 12.0))
	_sub_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(_sub_panel)

	var sub_vb: VBoxContainer = _sub_panel.body
	sub_vb.add_theme_constant_override("separation", 8)

	var sub_hdr_row := HBoxContainer.new()
	sub_hdr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_hdr_row.add_theme_constant_override("separation", 8)
	sub_vb.add_child(sub_hdr_row)

	_sub_hdr_pill = ToonKit.ToonPill.new("RANK - PRAJURIT", ToonStyle.PANEL_DEEP, GOLD, 11)
	sub_hdr_row.add_child(_sub_hdr_pill)

	var hdr_sp := Control.new()
	hdr_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_hdr_row.add_child(hdr_sp)

	_sync_mode_pill = ToonKit.ToonPill.new("MODE BEBAS - SYNC STUDIO", Color(0.08, 0.44, 0.28), Color(1.0, 1.0, 1.0), 10)
	sub_hdr_row.add_child(_sync_mode_pill)

	_sub_row = HBoxContainer.new()
	_sub_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sub_row.add_theme_constant_override("separation", 12)
	sub_vb.add_child(_sub_row)

func _major_index_for_rp(rp: int) -> int:
	return CyberPageKit.major_index_for_rp(rp)

func _update_season_pill() -> void:
	if _season_pill == null or _season_pill.label == null:
		return
	var rc: Node = get_node_or_null("/root/RankingClient")
	var season_s: String = String(rc.active_season) if (rc != null and "active_season" in rc and String(rc.active_season) != "") else "S1-2026"
	_season_pill.label.text = season_s

func refresh() -> void:
	_connect_clients()
	_render_state(true)

func refresh_all() -> void:
	refresh()

func _select_major(idx: int) -> void:
	_selected_major_idx = clampi(idx, 0, _major_tiers().size() - 1)
	_render_ladder_and_subs()

func _render_state(reset_selection: bool) -> void:
	var rc: Node = get_node_or_null("/root/RankingClient")
	var rp: int = 0
	var vp: int = 0
	var wins: int = 0
	var matches: int = 0
	var b_streak: int = 0
	var tier_s: String = "Prajurit"
	var lv_n: int = 1
	if rc != null:
		if "rank_points" in rc:
			rp = int(rc.rank_points)
		if "vp_total" in rc:
			vp = int(rc.vp_total)
		if "local_wins" in rc:
			wins = int(rc.local_wins)
		if "local_matches" in rc:
			matches = int(rc.local_matches)
		if "best_streak" in rc:
			b_streak = int(rc.best_streak)
		if "tier" in rc and String(rc.tier) != "":
			tier_s = String(rc.tier)
		if rc.has_method("get_player_level"):
			lv_n = int(rc.get_player_level())

	_cached_rp = rp
	_cached_tier = tier_s
	var cur_major_idx: int = _major_index_for_rp(rp)
	if reset_selection or _selected_major_idx < 0:
		_selected_major_idx = cur_major_idx

	_update_season_pill()
	if _vp_pill_lbl != null:
		_vp_pill_lbl.text = "%d VP" % vp

	var cur_td: Dictionary = _major_tiers()[cur_major_idx]
	var cur_col: Color = cur_td["col"] as Color
	if _hero_emblem_ring != null:
		_hero_emblem_ring.add_theme_stylebox_override("panel", ToonStyle.with_margins(
			ToonStyle.sbox(ToonStyle.PANEL_DEEP, 61, cur_col, 3, 5, 6), 10.0, 10.0, 10.0, 10.0))
	if _hero_emblem_tex != null:
		_hero_emblem_tex.texture = CyberPageKit.rank_texture(cur_major_idx)
	if _hero_stars_lbl != null:
		_hero_stars_lbl.text = "TIER %d / %d" % [cur_major_idx + 1, MAJOR_TIER_STYLE.size()]
		_hero_stars_lbl.add_theme_color_override("font_color", cur_col.lightened(0.15))
	var is_unranked: bool = tier_s.strip_edges().to_lower() in ["unranked", "belum berperingkat"]
	if _hero_tier_lbl != null:
		_hero_tier_lbl.text = "BELUM BERPERINGKAT" if is_unranked else String(cur_td["title"])
	if _hero_rp_lbl != null:
		_hero_rp_lbl.text = "%d PTS  |  Lv. %d" % [rp, lv_n]

	var ratio_val: float = 1.0
	var next_txt: String = "Puncak Gelar Raja Tercapai!"
	if rc != null and rc.has_method("next_tier_info"):
		var nti: Dictionary = rc.next_tier_info(rp)
		ratio_val = float(nti.get("ratio", 0.0))
		if not bool(nti.get("is_max", false)):
			var rem: int = int(nti.get("remaining_rp", 0))
			var next_t: String = String(nti.get("next_tier", "Ksatria"))
			next_txt = "Menuju %s - %d / %d PTS (+%d lagi)" % [next_t, rp, rp + rem, rem]

	if _hero_bar != null:
		_hero_bar.value = clampf(ratio_val * 100.0, 0.0, 100.0)
	if _next_lbl != null:
		_next_lbl.text = next_txt

	var wr_pct: int = int(round(float(wins) * 100.0 / float(maxi(1, matches)))) if matches > 0 else 0
	if _stat_wins != null:
		_stat_wins.text = str(wins)
	if _stat_matches != null:
		_stat_matches.text = str(matches)
	if _stat_wr != null:
		_stat_wr.text = "%d%%" % wr_pct
	if _stat_streak != null:
		_stat_streak.text = "x%d" % b_streak

	_refresh_account_card(lv_n)
	_render_ladder_and_subs()

func _resolve_gift_info(cat: String, item_id: String) -> Dictionary:
	var clean_id: String = item_id.strip_edges()
	var title: String = clean_id.replace("_", " ").capitalize()
	var tex: Texture2D = null
	var swatch: Color = CYAN
	var dlc: Node = get_node_or_null("/root/DlcManager")

	if cat == "avatar":
		tex = AvatarCatalog.load_avatar(clean_id)
		swatch = CYAN
		for av in AvatarCatalog.AVATARS:
			if av is Dictionary and String((av as Dictionary).get("id", "")) == clean_id:
				title = String((av as Dictionary).get("name", title))
				break
	elif cat == "pawn":
		swatch = GOLD
		var p_def: Dictionary = PawnCatalog.find_pawn(clean_id)
		if not p_def.is_empty():
			title = String(p_def.get("name", title))
			tex = PawnCatalog.load_thumb(p_def)
		if tex == null:
			var t_path: String = "res://assets/pawns/thumbs/%s.jpg" % clean_id
			if ResourceLoader.exists(t_path):
				tex = load(t_path) as Texture2D
			elif dlc != null and dlc.has_method("get_thumb_texture"):
				tex = dlc.call("get_thumb_texture", clean_id) as Texture2D
	elif cat == "flag":
		swatch = EMERALD
		title = LudoCatalog.get_flag_title(clean_id)
		var fdef: Dictionary = LudoCatalog.load_flag_def(clean_id)
		if fdef.has("texture") and fdef["texture"] is Texture2D:
			tex = fdef["texture"] as Texture2D
		elif fdef.has("primary_color") and fdef["primary_color"] is Color:
			swatch = fdef["primary_color"] as Color
		if tex == null and dlc != null and dlc.has_method("get_thumb_texture"):
			tex = dlc.call("get_thumb_texture", clean_id) as Texture2D
	elif cat == "dice":
		swatch = VIOLET
		title = LudoCatalog.get_dice_title(clean_id)
		tex = LudoCatalog.get_dice_thumb_texture(clean_id)
		var ddef: Dictionary = LudoCatalog.load_dice_def(clean_id)
		if ddef.has("base_color") and ddef["base_color"] is Color:
			swatch = ddef["base_color"] as Color
		if tex == null and dlc != null and dlc.has_method("get_thumb_texture"):
			tex = dlc.call("get_thumb_texture", clean_id) as Texture2D

	return {"id": clean_id, "title": title, "tex": tex, "swatch": swatch}

func _fallback_gift_icon(cat_key: String) -> Texture2D:
	var p: String = "res://assets/ui/toon/icon_bp_chest.png"
	if cat_key == "dice":
		p = "res://assets/ui/toon/icon_rule_dice.png"
	elif cat_key == "pawn":
		p = "res://assets/ui/toon/icon_bp_crown.png"
	elif cat_key == "flag":
		p = "res://assets/ui/toon/icon_rule_shield.png"
	elif cat_key == "avatar":
		p = "res://assets/ui/toon/icon_rule_star.png"
	if ResourceLoader.exists(p):
		return load(p) as Texture2D
	return null

func _build_gift_card(cat_label: String, cat_key: String, item_id: String, accent: Color, tier_name: String, reached: bool, enforce_locks: bool) -> PanelContainer:
	var info: Dictionary = _resolve_gift_info(cat_key, item_id)
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_SHRINK_END
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.custom_minimum_size = Vector2(174, 58)
	var border_c: Color = EMERALD if reached else (accent.lightened(0.12) if not enforce_locks else AMBER)
	var bg_c: Color = Color(0.08, 0.28, 0.62, 0.96) if reached else Color(0.05, 0.16, 0.42, 0.96)
	card.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(bg_c, 13, border_c, 2, 3, 3), 7.0, 5.0, 8.0, 6.0))

	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 8)
	card.add_child(hb)

	# Kotak preview visual mungil & tajam (40x40)
	var icon_box := PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(40, 40)
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_box.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var sw: Color = info["swatch"] as Color
	icon_box.add_theme_stylebox_override("panel", ToonStyle.sbox(sw.darkened(0.48), 10, accent, 2, 2, 2))
	hb.add_child(icon_box)

	var tex: Texture2D = info["tex"] as Texture2D
	if tex == null:
		tex = _fallback_gift_icon(cat_key)
	if tex != null:
		var tr := TextureRect.new()
		tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cat_key == "avatar" else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = tex
		tr.modulate = Color(1, 1, 1, 1) if (reached or not enforce_locks) else Color(0.58, 0.64, 0.78, 0.88)
		icon_box.add_child(tr)

	# Info kanan super ringkas & bersih
	var ivb := VBoxContainer.new()
	ivb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ivb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ivb.add_theme_constant_override("separation", 1)
	hb.add_child(ivb)

	var top_r := HBoxContainer.new()
	top_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_r.add_theme_constant_override("separation", 4)
	ivb.add_child(top_r)

	var cat_lbl := UiTheme.label(cat_label, 9, accent.lightened(0.26), 1)
	cat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	cat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_r.add_child(cat_lbl)

	var st_col: Color = EMERALD if reached else (CYAN if not enforce_locks else AMBER)
	var st_short: String = "MILIKMU" if reached else ("OPEN" if not enforce_locks else "LOCK")
	var badge_l := UiTheme.label(st_short, 8, st_col.lightened(0.18), 1)
	badge_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_r.add_child(badge_l)

	var nm_lbl := UiTheme.label(String(info["title"]), 11, Color(1.0, 1.0, 1.0), 2)
	nm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nm_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ivb.add_child(nm_lbl)

	var sub_txt: String = "Terbuka" if reached else (("Target " + tier_name) if not enforce_locks else ("Buka di " + tier_name))
	var st_lbl := UiTheme.label(sub_txt, 9, TEXT_SOFT, 1)
	st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	st_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ivb.add_child(st_lbl)

	return card

func _render_ladder_and_subs() -> void:
	var rp: int = _cached_rp
	var tier_s: String = _cached_tier
	var eff_tier_lo: String = "prajurit" if (tier_s.strip_edges() == "" or tier_s.strip_edges().to_lower() in ["unranked", "belum berperingkat"]) else tier_s.strip_edges().to_lower()
	var cur_major_idx: int = _major_index_for_rp(rp)
	var sel_idx: int = clampi(_selected_major_idx, 0, _major_tiers().size() - 1)

	if _ladder_row != null:
		for ch in _ladder_row.get_children():
			ch.queue_free()
		for i in range(_major_tiers().size()):
			var td: Dictionary = _major_tiers()[i]
			var subs: Array = td["sub_mins"]
			var base_rp: int = int(subs[0])
			var is_cur: bool = (i == cur_major_idx)
			var is_sel: bool = (i == sel_idx)
			var unlocked: bool = rp >= base_rp
			var t_col: Color = td["col"] as Color

			var tile := PanelContainer.new()
			tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tile.custom_minimum_size = Vector2(0, 96)
			var bg_c: Color = Color(0.16, 0.50, 0.96) if is_sel else ToonStyle.PANEL_DEEP
			var bd_c: Color = GOLD if is_sel else (t_col if is_cur else (EMERALD if unlocked else ToonStyle.PANEL_LIGHT))
			tile.add_theme_stylebox_override("panel", ToonStyle.with_margins(
				ToonStyle.sbox(bg_c, 16, bd_c, 3 if is_sel else 2, 5 if is_sel else 4, 5 if is_sel else 3), 6.0, 6.0, 6.0, 8.0))
			tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var idx_cap: int = i
			tile.gui_input.connect(func(ev: InputEvent):
				if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					_select_major(idx_cap)
			)
			_ladder_row.add_child(tile)

			var tvb := VBoxContainer.new()
			tvb.alignment = BoxContainer.ALIGNMENT_CENTER
			tvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tvb.add_theme_constant_override("separation", 2)
			tile.add_child(tvb)

			var emb := TextureRect.new()
			emb.custom_minimum_size = Vector2(46, 46)
			emb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			emb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			emb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			emb.texture = CyberPageKit.rank_texture(i)
			emb.modulate = Color(1, 1, 1, 1) if (unlocked or is_sel) else Color(0.76, 0.84, 0.96, 0.88)
			tvb.add_child(emb)

			var nl := UiTheme.label(String(td["title"]), 11, GOLD if is_sel else Color(1.0, 1.0, 1.0), 2)
			nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tvb.add_child(nl)

			var st_txt: String = "AKTIF" if is_cur else ("TERBUKA" if unlocked else "%d PTS" % base_rp)
			var st_col: Color = GOLD if is_cur else (EMERALD if unlocked else TEXT_SOFT)
			var sl := UiTheme.label(st_txt, 10, st_col, 1)
			sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tvb.add_child(sl)

	var sel_td: Dictionary = _major_tiers()[sel_idx]
	var sel_key: String = String(sel_td["key"])
	var sel_col: Color = sel_td["col"] as Color
	var sel_subs: Array = sel_td["sub_mins"]
	var req_rp: int = int(sel_subs[0])
	var is_exact: bool = (sel_key.to_lower() == eff_tier_lo)
	var done_sub: bool = rp >= req_rp

	# Baca konfigurasi hadiah rank live dari DlcManager (sync Studio / Admin Panel)
	var dlc: Node = get_node_or_null("/root/DlcManager")
	var r_cfg: Dictionary = dlc.call("get_rank_rewards_config") as Dictionary if (dlc != null and dlc.has_method("get_rank_rewards_config")) else {}
	var enforce_locks: bool = bool(r_cfg.get("enforce_rank_locks", false))
	var rewards: Dictionary = dlc.call("get_rank_reward_for_tier", sel_key) as Dictionary if (dlc != null and dlc.has_method("get_rank_reward_for_tier")) else {
		"avatar": "av_01", "pawn": "classic_buddy", "flag": "classic", "dice": "classic"
	}

	if _sub_hdr_pill != null and _sub_hdr_pill.label != null:
		_sub_hdr_pill.label.text = "RANK - %s" % sel_key.to_upper()
	if _sync_mode_pill != null and _sync_mode_pill.label != null:
		if enforce_locks:
			_sync_mode_pill.label.text = "KUNCI RANK AKTIF (STUDIO)"
			_sync_mode_pill.set_colors(Color(0.84, 0.44, 0.08), Color(1.0, 1.0, 1.0))
		else:
			_sync_mode_pill.label.text = "MODE BEBAS - SYNC STUDIO"
			_sync_mode_pill.set_colors(Color(0.10, 0.56, 0.34), Color(1.0, 1.0, 1.0))

	if _sub_row != null:
		for ch in _sub_row.get_children():
			ch.queue_free()

		# Kiri: Kartu Showcase Rank Estetik (luas & elegan di sisi kiri)
		var left_card := PanelContainer.new()
		left_card.custom_minimum_size = Vector2(248, 0)
		left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var c_bd: Color = GOLD if is_exact else (EMERALD if done_sub else sel_col)
		var c_bg: Color = Color(0.08, 0.22, 0.52, 0.96) if is_exact else ToonStyle.PANEL_DEEP
		left_card.add_theme_stylebox_override("panel", ToonStyle.with_margins(
			ToonStyle.sbox(c_bg, 20, c_bd, 3, 6, 6), 14.0, 10.0, 14.0, 12.0))
		_sub_row.add_child(left_card)

		var cvb := VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cvb.alignment = BoxContainer.ALIGNMENT_CENTER
		cvb.add_theme_constant_override("separation", 6)
		left_card.add_child(cvb)

		var st_pill := ToonKit.ToonPill.new("★ TIER %d / %d" % [sel_idx + 1, _major_tiers().size()], sel_col.darkened(0.28), Color(1.0, 1.0, 1.0), 10)
		st_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cvb.add_child(st_pill)

		var emb_c := CenterContainer.new()
		cvb.add_child(emb_c)
		var emb_halo := PanelContainer.new()
		emb_halo.custom_minimum_size = Vector2(106, 106)
		emb_halo.add_theme_stylebox_override("panel", ToonStyle.with_margins(
			ToonStyle.sbox(Color(0.04, 0.13, 0.34, 0.95), 53, c_bd, 3, 5, 5), 8.0, 8.0, 8.0, 8.0))
		emb_c.add_child(emb_halo)
		var d_tex := TextureRect.new()
		d_tex.custom_minimum_size = Vector2(86, 86)
		d_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		d_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		d_tex.texture = CyberPageKit.rank_texture(sel_idx)
		d_tex.modulate = Color(1.0, 1.0, 1.0, 1.0) if (done_sub or is_exact) else Color(0.80, 0.88, 0.98, 0.92)
		emb_halo.add_child(d_tex)

		cvb.add_child(UiTheme.label(sel_key.to_upper(), 22, GOLD if is_exact else Color(1.0, 1.0, 1.0), 4))

		var cap_rp: int = int(sel_td.get("cap", req_rp))
		var range_txt: String = ("Rentang : %d - %d PTS" % [req_rp, maxi(req_rp, cap_rp - 1)]) if cap_rp > req_rp else ("Syarat : %d+ PTS" % req_rp)
		cvb.add_child(UiTheme.label(range_txt, 11, TEXT_SOFT, 1))

		# Mini progress bar menuju tier terpilih
		var tier_pb := _make_bar(8.0, c_bd)
		tier_pb.custom_minimum_size = Vector2(180, 8)
		tier_pb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var pct_to_tier: float = 100.0 if done_sub else clampf(float(rp) * 100.0 / float(maxi(1, req_rp)), 0.0, 100.0)
		tier_pb.value = pct_to_tier
		cvb.add_child(tier_pb)

		var rib_txt: String = "POSISI SAAT INI" if is_exact else ("TERCAPAI" if done_sub else "KURANG %d PTS" % maxi(0, req_rp - rp))
		var rib_bg: Color = GOLD if is_exact else (Color(0.12, 0.62, 0.36) if done_sub else Color(0.14, 0.48, 0.92))
		var rib_fg: Color = ToonStyle.INK_BLUE if is_exact else Color(1.0, 1.0, 1.0)
		var rib_pill := ToonKit.ToonPill.new(rib_txt, rib_bg, rib_fg, 11)
		rib_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cvb.add_child(rib_pill)

		# Kanan: 4 Kotak Gift Hadiah Naik Rank (Compact lebih kecil & rata sebelah kanan)
		var gift_wrap := VBoxContainer.new()
		gift_wrap.size_flags_horizontal = Control.SIZE_SHRINK_END
		gift_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		gift_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
		gift_wrap.add_theme_constant_override("separation", 6)
		_sub_row.add_child(gift_wrap)

		var g_hdr_row := HBoxContainer.new()
		g_hdr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g_hdr_row.alignment = BoxContainer.ALIGNMENT_END
		g_hdr_row.add_theme_constant_override("separation", 6)
		gift_wrap.add_child(g_hdr_row)
		if ResourceLoader.exists("res://assets/ui/toon/icon_bp_chest.png"):
			var ch_ic := TextureRect.new()
			ch_ic.texture = load("res://assets/ui/toon/icon_bp_chest.png") as Texture2D
			ch_ic.custom_minimum_size = Vector2(18, 18)
			ch_ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ch_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			g_hdr_row.add_child(ch_ic)
		var g_hdr := UiTheme.label("HADIAH %s · 4 SLOT" % sel_key.to_upper(), 11, GOLD, 2)
		g_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		g_hdr_row.add_child(g_hdr)

		var gift_grid := GridContainer.new()
		gift_grid.columns = 2
		gift_grid.size_flags_horizontal = Control.SIZE_SHRINK_END
		gift_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		gift_grid.add_theme_constant_override("h_separation", 8)
		gift_grid.add_theme_constant_override("v_separation", 8)
		gift_wrap.add_child(gift_grid)

		gift_grid.add_child(_build_gift_card("AVATAR", "avatar", String(rewards.get("avatar", "av_01")), CYAN, sel_key, done_sub, enforce_locks))
		gift_grid.add_child(_build_gift_card("PION 3D", "pawn", String(rewards.get("pawn", "classic_buddy")), GOLD, sel_key, done_sub, enforce_locks))
		gift_grid.add_child(_build_gift_card("BENDERA", "flag", String(rewards.get("flag", "classic")), EMERALD, sel_key, done_sub, enforce_locks))
		gift_grid.add_child(_build_gift_card("DADU 3D", "dice", String(rewards.get("dice", "classic")), VIOLET, sel_key, done_sub, enforce_locks))

		# Strip info ringkas rata kanan di bawah kotak hadiah
		var tip_bar := PanelContainer.new()
		tip_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tip_bar.custom_minimum_size = Vector2(356, 0)
		tip_bar.add_theme_stylebox_override("panel", ToonStyle.with_margins(
			ToonStyle.sbox(Color(0.05, 0.20, 0.54, 0.92), 11, ToonStyle.PANEL_LIGHT, 2, 2, 2), 10.0, 5.0, 10.0, 6.0))
		var tip_txt: String = "Mode OPEN: semua hadiah bebas dipakai sambil kejar %s." % sel_key.to_upper() if not enforce_locks else "Capai %d PTS untuk membuka 4 hadiah %s." % [req_rp, sel_key.to_upper()]
		var tip_lbl := UiTheme.label(tip_txt, 10, TEXT_SOFT, 1)
		tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip_bar.add_child(tip_lbl)
		gift_wrap.add_child(tip_bar)

func _refresh_account_card(lv_n: int) -> void:
	if _acct_avatar_tex != null:
		_acct_avatar_tex.texture = AvatarCatalog.load_avatar(PlayerProfile.avatar_id())
	if _acct_avatar_ring != null:
		var fcol: Color = AvatarCatalog.frame_color(PlayerProfile.frame_id())
		_acct_avatar_ring.add_theme_stylebox_override("panel", ToonStyle.sbox(ToonStyle.INK_BLUE, 22, fcol, 2, 2, 2))
	if _acct_name_lbl != null:
		_acct_name_lbl.text = PlayerProfile.player_name()
	if _acct_status_lbl != null:
		var ga: Node = get_node_or_null("/root/GoogleAuth")
		var linked: bool = ga != null and ga.has_method("is_linked") and bool(ga.call("is_linked"))
		if linked:
			var em: String = String(ga.email_masked) if "email_masked" in ga else "Google"
			_acct_status_lbl.text = "Google - %s" % em
			_acct_status_lbl.add_theme_color_override("font_color", EMERALD)
		else:
			_acct_status_lbl.text = "Mode Tamu - Lv. %d" % lv_n
			_acct_status_lbl.add_theme_color_override("font_color", TEXT_SOFT)
