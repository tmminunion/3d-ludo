extends VBoxContainer
# SeasonProgressPage.gd — Halaman Road to Raja / Season Progress bergaya ToonKit cerah (selaras sub-lobby):
# - Header: tombol 3D KEMBALI (biru), plakat ROAD TO RAJA (bingkai emas), pil Season + VP, & tombol 3D SYNC (emas)
# - Kolom Kiri: Panel Pangkat Aktif (emblem, tier, PTS, progress bar, kartu akun, 4 statistik)
# - Kolom Kanan: Panel Jalur Tembusan Rank (6 tier interaktif) & Panel Deskripsi Rank (kartu stage + pil status)

const UiTheme = preload("res://scripts/UiTheme.gd")
const CyberPageKit = preload("res://scripts/CyberPageKit.gd")
const PlayerProfile = preload("res://scripts/PlayerProfile.gd")
const AvatarCatalog = preload("res://scripts/AvatarCatalog.gd")
const ToonKit = preload("res://scripts/ToonKit.gd")
const ToonStyle = preload("res://scripts/ToonStyle.gd")

const GOLD: Color = ToonStyle.GOLD
const AMBER: Color = Color(1.0, 0.68, 0.14)
const EMERALD: Color = Color(0.18, 0.88, 0.44)

signal back_requested

var _season_pill: Label = null
var _vp_pill: Label = null
var _hero_panel: PanelContainer = null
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
var _sub_hdr_lbl: Label = null
var _sub_row: HBoxContainer = null
var _countdown_timer: Timer = null

var _selected_major_idx: int = -1
var _cached_rp: int = 0
var _cached_tier: String = "Prajurit"

const MAJOR_TIER_STYLE: Array = [
	{"key": "Prajurit",   "title": "PRAJURIT",   "stars": 1, "col": Color(0.92, 0.58, 0.24)},
	{"key": "Ksatria",    "title": "KSATRIA",    "stars": 2, "col": Color(0.86, 0.56, 0.30)},
	{"key": "Tumenggung", "title": "TUMENGGUNG", "stars": 3, "col": Color(0.68, 0.82, 0.96)},
	{"key": "Adipati",    "title": "ADIPATI",    "stars": 4, "col": Color(1.00, 0.80, 0.22)},
	{"key": "Patih",      "title": "PATIH",      "stars": 5, "col": Color(0.18, 0.82, 1.00)},
	{"key": "Raja",       "title": "RAJA",       "stars": 6, "col": Color(0.84, 0.38, 1.00)},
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
	_connect_client()
	_build_ui()
	refresh()

func _connect_client() -> void:
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc == null:
		return
	if rc.has_signal("leaderboard_loaded") and not rc.leaderboard_loaded.is_connected(_on_synced):
		rc.leaderboard_loaded.connect(_on_synced)

func _on_synced(_ok: bool, _data: Dictionary) -> void:
	_render_state(false)

func _make_pill(txt: String, bg: Color, border: Color, fg: Color = Color(1, 1, 1), fs: int = 13) -> Array:
	var pc := PanelContainer.new()
	pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pc.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(bg, 16, border, 2, 4, 3), 12.0, 5.0, 12.0, 6.0))
	var lb := UiTheme.label(txt, fs, fg, 3)
	pc.add_child(lb)
	return [pc, lb]

func _make_bar(bar_h: float, fill_col: Color) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.min_value = 0.0
	pb.max_value = 100.0
	pb.value = 0.0
	pb.custom_minimum_size = Vector2(0, bar_h)
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = ToonStyle.PANEL_DEEP
	bg_sb.set_corner_radius_all(int(bar_h * 0.5))
	bg_sb.border_color = ToonStyle.PANEL_LIGHT
	bg_sb.set_border_width_all(2)
	pb.add_theme_stylebox_override("background", bg_sb)
	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = fill_col
	fill_sb.set_corner_radius_all(int(bar_h * 0.5))
	fill_sb.border_color = fill_col.lightened(0.4)
	fill_sb.border_width_top = 2
	fill_sb.border_width_bottom = 2
	pb.add_theme_stylebox_override("fill", fill_sb)
	return pb

func _make_stat_tile(title_txt: String, accent: Color) -> Dictionary:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_DEEP, 14, accent, 2, 4, 3), 10.0, 6.0, 10.0, 8.0))
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 1)
	tile.add_child(vb)
	var k_l := UiTheme.label(title_txt, 11, ToonStyle.TEXT_SOFT, 2)
	vb.add_child(k_l)
	var v_l := UiTheme.label("0", 17, Color(1.0, 0.92, 0.42), 4)
	vb.add_child(v_l)
	return {"panel": tile, "val": v_l}

func _build_ui() -> void:
	var outer := MarginContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("margin_left", 18)
	outer.add_theme_constant_override("margin_right", 18)
	outer.add_theme_constant_override("margin_top", 12)
	outer.add_theme_constant_override("margin_bottom", 12)
	add_child(outer)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 10)
	outer.add_child(root_vb)

	# 1. HEADER TOON
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vb.add_child(head)

	var back_b: Button = ToonKit.btn("KEMBALI", "blue", 15, Vector2(138, 48))
	back_b.pressed.connect(func(): back_requested.emit())
	head.add_child(back_b)

	var title_wrap := CenterContainer.new()
	title_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_DEEP, 26, GOLD, 4, 8, 10), 22.0, 5.0, 22.0, 9.0))
	var phb := HBoxContainer.new()
	phb.alignment = BoxContainer.ALIGNMENT_CENTER
	phb.add_theme_constant_override("separation", 10)
	plate.add_child(phb)
	for ip in ["res://assets/ui/toon/icon_bp_crown.png"]:
		if ResourceLoader.exists(ip):
			var tr := TextureRect.new()
			tr.texture = load(ip) as Texture2D
			tr.custom_minimum_size = Vector2(28, 28)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			phb.add_child(tr)
	var ttl_l := UiTheme.label("SEASON & PANGKAT", 22, Color(1.0, 0.90, 0.34), 7)
	ttl_l.add_theme_color_override("font_outline_color", ToonStyle.INK_BLUE)
	phb.add_child(ttl_l)
	if ResourceLoader.exists("res://assets/ui/toon/icon_rule_star.png"):
		var tr2 := TextureRect.new()
		tr2.texture = load("res://assets/ui/toon/icon_rule_star.png") as Texture2D
		tr2.custom_minimum_size = Vector2(24, 24)
		tr2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr2.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		phb.add_child(tr2)
	title_wrap.add_child(plate)
	head.add_child(title_wrap)

	var right_hb := HBoxContainer.new()
	right_hb.add_theme_constant_override("separation", 8)
	right_hb.alignment = BoxContainer.ALIGNMENT_END
	head.add_child(right_hb)

	var sp_pair: Array = _make_pill("S1-2026", ToonStyle.PANEL_DEEP, ToonStyle.PANEL_LIGHT, Color(1, 1, 1), 13)
	_season_pill = sp_pair[1]
	right_hb.add_child(sp_pair[0])

	var vp_pair: Array = _make_pill("0 VP", ToonStyle.PANEL_DEEP, GOLD, Color(1.0, 0.90, 0.36), 13)
	_vp_pill = vp_pair[1]
	right_hb.add_child(vp_pair[0])

	var sync_b: Button = ToonKit.btn("SYNC", "gold", 15, Vector2(106, 48))
	sync_b.pressed.connect(func():
		var rc: Node = get_node_or_null("/root/RankingClient")
		if rc != null:
			if rc.has_method("flush_queue"):
				rc.flush_queue()
			if rc.has_method("fetch_leaderboard"):
				rc.fetch_leaderboard(25)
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

	# --- Kolom Kiri: Panel Pangkat Aktif ---
	_hero_panel = PanelContainer.new()
	_hero_panel.custom_minimum_size = Vector2(318, 0)
	_hero_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hero_panel.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_BLUE, 26, GOLD, 4, 6, 10), 16.0, 14.0, 16.0, 14.0))
	body.add_child(_hero_panel)

	var hero_vb := VBoxContainer.new()
	hero_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero_vb.add_theme_constant_override("separation", 6)
	_hero_panel.add_child(hero_vb)

	var hero_pill := ToonKit.ToonPill.new("PANGKAT AKTIF", GOLD, ToonStyle.INK_BLUE, 12)
	hero_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hero_vb.add_child(hero_pill)

	var emb_center := CenterContainer.new()
	emb_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_vb.add_child(emb_center)
	_hero_emblem_tex = TextureRect.new()
	_hero_emblem_tex.custom_minimum_size = Vector2(132, 132)
	_hero_emblem_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hero_emblem_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_hero_emblem_tex.texture = CyberPageKit.rank_texture(0)
	emb_center.add_child(_hero_emblem_tex)

	_hero_stars_lbl = UiTheme.label("TIER 1 / 6", 12, Color(1.0, 0.90, 0.36), 3)
	hero_vb.add_child(_hero_stars_lbl)

	_hero_tier_lbl = UiTheme.label("PRAJURIT", 24, Color(1.0, 1.0, 1.0), 6)
	hero_vb.add_child(_hero_tier_lbl)

	_hero_rp_lbl = UiTheme.label("0 PTS  |  Lv. 1", 13, ToonStyle.TEXT_SOFT, 3)
	hero_vb.add_child(_hero_rp_lbl)

	_hero_bar = _make_bar(13.0, GOLD)
	hero_vb.add_child(_hero_bar)

	_next_lbl = UiTheme.label("Pencapaian berikutnya: memuat...", 11, Color(0.68, 1.0, 0.78), 2)
	_next_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hero_vb.add_child(_next_lbl)

	var spacer_top := Control.new()
	spacer_top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero_vb.add_child(spacer_top)

	# Kartu Identitas Akun Pemain
	var acct_card := PanelContainer.new()
	acct_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acct_card.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_DEEP, 16, ToonStyle.PANEL_LIGHT, 2, 4, 4), 10.0, 8.0, 10.0, 8.0))
	hero_vb.add_child(acct_card)

	var acct_hb := HBoxContainer.new()
	acct_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	acct_hb.add_theme_constant_override("separation", 10)
	acct_card.add_child(acct_hb)

	_acct_avatar_ring = PanelContainer.new()
	_acct_avatar_ring.custom_minimum_size = Vector2(46, 46)
	_acct_avatar_ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_acct_avatar_ring.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	_acct_avatar_ring.add_theme_stylebox_override("panel", ToonStyle.sbox(ToonStyle.PANEL_DEEP, 23, GOLD, 3))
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

	_acct_name_lbl = UiTheme.label("Pemain", 14, Color(1.0, 1.0, 1.0), 3)
	_acct_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_acct_name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	acct_info.add_child(_acct_name_lbl)

	_acct_status_lbl = UiTheme.label("Mode Tamu · Lv. 1", 11, ToonStyle.TEXT_SOFT, 2)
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
	var t_matches: Dictionary = _make_stat_tile("Match", ToonStyle.PANEL_LIGHT)
	var t_wr: Dictionary = _make_stat_tile("Winrate", EMERALD)
	var t_streak: Dictionary = _make_stat_tile("Win Streak", AMBER)
	_stat_wins = t_wins["val"] as Label
	_stat_matches = t_matches["val"] as Label
	_stat_wr = t_wr["val"] as Label
	_stat_streak = t_streak["val"] as Label
	stat_grid.add_child(t_wins["panel"] as Control)
	stat_grid.add_child(t_matches["panel"] as Control)
	stat_grid.add_child(t_wr["panel"] as Control)
	stat_grid.add_child(t_streak["panel"] as Control)

	# --- Kolom Kanan: JALUR TEMBUSAN RANK + DESKRIPSI RANK ---
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 12)
	body.add_child(right_vb)

	# Kanan Atas: JALUR TEMBUSAN RANK
	var track_box := PanelContainer.new()
	track_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track_box.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_BLUE, 24, GOLD, 4, 6, 8), 14.0, 12.0, 14.0, 14.0))
	right_vb.add_child(track_box)

	var track_vb := VBoxContainer.new()
	track_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	track_vb.add_theme_constant_override("separation", 10)
	track_box.add_child(track_vb)

	var th_pill := ToonKit.ToonPill.new("JALUR TEMBUSAN RANK", GOLD, ToonStyle.INK_BLUE, 13)
	th_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	track_vb.add_child(th_pill)

	_ladder_row = HBoxContainer.new()
	_ladder_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ladder_row.add_theme_constant_override("separation", 8)
	track_vb.add_child(_ladder_row)

	# Kanan Bawah: DESKRIPSI RANK
	var sub_box := PanelContainer.new()
	sub_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sub_box.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_BLUE, 24, GOLD, 4, 6, 8), 14.0, 12.0, 14.0, 14.0))
	right_vb.add_child(sub_box)

	var sub_vb := VBoxContainer.new()
	sub_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sub_vb.add_theme_constant_override("separation", 10)
	sub_box.add_child(sub_vb)

	var sh_pair: Array = _make_pill("DESKRIPSI RANK", ToonStyle.PANEL_DEEP, GOLD, Color(1.0, 0.90, 0.36), 13)
	sh_pair[0].size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_sub_hdr_lbl = sh_pair[1]
	sub_vb.add_child(sh_pair[0])

	_sub_row = HBoxContainer.new()
	_sub_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sub_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_sub_row.add_theme_constant_override("separation", 10)
	sub_vb.add_child(_sub_row)

func _major_index_for_rp(rp: int) -> int:
	return CyberPageKit.major_index_for_rp(rp)

func _update_season_pill() -> void:
	if _season_pill == null:
		return
	var rc: Node = get_node_or_null("/root/RankingClient")
	var season_s: String = String(rc.active_season) if (rc != null and "active_season" in rc and String(rc.active_season) != "") else "S1-2026"
	_season_pill.text = season_s

func refresh() -> void:
	_connect_client()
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
	if _vp_pill != null:
		_vp_pill.text = "%d VP" % vp

	var cur_td: Dictionary = _major_tiers()[cur_major_idx]
	if _hero_emblem_tex != null:
		_hero_emblem_tex.texture = CyberPageKit.rank_texture(cur_major_idx)
	if _hero_stars_lbl != null:
		_hero_stars_lbl.text = "TIER %d / %d" % [cur_major_idx + 1, MAJOR_TIER_STYLE.size()]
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
			next_txt = "Menuju %s · %d / %d PTS (+%d lagi)" % [next_t, rp, rp + rem, rem]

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

			var tile := PanelContainer.new()
			tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tile.custom_minimum_size = Vector2(0, 114)
			var bg_c: Color = Color(0.14, 0.36, 0.84) if is_sel else ToonStyle.PANEL_DEEP
			var bd_c: Color = Color(1, 1, 1) if is_sel else (GOLD if is_cur else (EMERALD if unlocked else ToonStyle.PANEL_LIGHT))
			tile.add_theme_stylebox_override("panel", ToonStyle.with_margins(
				ToonStyle.sbox(bg_c, 18, bd_c, 3 if is_sel else 2, 5 if is_sel else 4, 4), 6.0, 8.0, 6.0, 8.0))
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
			tvb.add_theme_constant_override("separation", 4)
			tile.add_child(tvb)

			var emb := TextureRect.new()
			emb.custom_minimum_size = Vector2(54, 54)
			emb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			emb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			emb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			emb.texture = CyberPageKit.rank_texture(i)
			emb.modulate = Color(1, 1, 1, 1) if (unlocked or is_sel) else Color(0.76, 0.82, 0.92, 0.88)
			tvb.add_child(emb)

			var nl := UiTheme.label(String(td["title"]), 11, Color(1.0, 0.92, 0.42) if is_sel else Color(1.0, 1.0, 1.0), 3)
			nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tvb.add_child(nl)

			var st_txt: String = "AKTIF" if is_cur else ("TERBUKA" if unlocked else "%d PTS" % base_rp)
			var st_col: Color = Color(1.0, 0.90, 0.36) if is_cur else (Color(0.55, 1.0, 0.68) if unlocked else ToonStyle.TEXT_SOFT)
			var sl := UiTheme.label(st_txt, 10, st_col, 2)
			sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tvb.add_child(sl)

	var sel_td: Dictionary = _major_tiers()[sel_idx]
	var sel_subs: Array = sel_td["sub_mins"]

	if _sub_hdr_lbl != null:
		_sub_hdr_lbl.text = "DESKRIPSI RANK  ·  %s" % String(sel_td["key"]).to_upper()

	if _sub_row != null:
		for ch in _sub_row.get_children():
			ch.queue_free()
		var labels: Array = ["C", "B", "A"] if sel_subs.size() == 3 else ["PEAK"]
		var stages: Array = ["STAGE I", "STAGE II", "STAGE III"] if sel_subs.size() == 3 else ["TIER %d / %d" % [sel_idx + 1, _major_tiers().size()]]

		for s_i in range(sel_subs.size()):
			var req_rp: int = int(sel_subs[s_i])
			var sub_label: String = ("%s %s" % [String(sel_td["key"]), String(labels[s_i])]) if sel_subs.size() == 3 else String(sel_td["key"])
			var is_exact: bool = (sub_label.to_lower() == eff_tier_lo)
			var done_sub: bool = rp >= req_rp

			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var c_bd: Color = GOLD if is_exact else (EMERALD if done_sub else ToonStyle.PANEL_LIGHT)
			card.add_theme_stylebox_override("panel", ToonStyle.with_margins(
				ToonStyle.sbox(ToonStyle.PANEL_DEEP, 20, c_bd, 3 if is_exact else 2, 5 if is_exact else 4, 6), 16.0, 14.0, 16.0, 14.0))
			_sub_row.add_child(card)

			var cvb := VBoxContainer.new()
			cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cvb.size_flags_vertical = Control.SIZE_EXPAND_FILL
			cvb.alignment = BoxContainer.ALIGNMENT_CENTER
			cvb.add_theme_constant_override("separation", 6)
			card.add_child(cvb)

			var st_pill := ToonKit.ToonPill.new(String(stages[s_i]), ToonStyle.PANEL_BLUE, Color(1, 1, 1), 12)
			st_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			cvb.add_child(st_pill)

			var emb_c := CenterContainer.new()
			cvb.add_child(emb_c)
			var d_tex := TextureRect.new()
			var esz: float = 104.0 if sel_subs.size() == 1 else 86.0
			d_tex.custom_minimum_size = Vector2(esz, esz)
			d_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			d_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			d_tex.texture = CyberPageKit.rank_texture(sel_idx)
			d_tex.modulate = Color(1.0, 1.0, 1.0, 1.0) if (done_sub or is_exact) else Color(0.84, 0.88, 0.96, 0.94)
			emb_c.add_child(d_tex)

			var d_name := UiTheme.label(sub_label.to_upper(), 22 if sel_subs.size() == 1 else 18, Color(1.0, 1.0, 1.0), 5)
			cvb.add_child(d_name)

			var cap_rp: int = int(sel_td.get("cap", req_rp))
			var range_txt: String = ("Rentang : %d - %d PTS" % [req_rp, maxi(req_rp, cap_rp - 1)]) if cap_rp > req_rp else ("Syarat : %d+ PTS" % req_rp)
			cvb.add_child(UiTheme.label(range_txt, 13, ToonStyle.TEXT_SOFT, 2))

			var rib_txt: String = "POSISI SAAT INI" if is_exact else ("TERCAPAI" if done_sub else "Kurang : %d PTS" % maxi(0, req_rp - rp))
			var rib_bg: Color = GOLD if is_exact else (EMERALD if done_sub else ToonStyle.kind_color("blue"))
			var rib_fg: Color = ToonStyle.INK_BLUE if is_exact else Color(1.0, 1.0, 1.0)
			var rib_pill := ToonKit.ToonPill.new(rib_txt, rib_bg, rib_fg, 13)
			rib_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			cvb.add_child(rib_pill)

func _refresh_account_card(lv_n: int) -> void:
	if _acct_avatar_tex != null:
		_acct_avatar_tex.texture = AvatarCatalog.load_avatar(PlayerProfile.avatar_id())
	if _acct_avatar_ring != null:
		var fcol: Color = AvatarCatalog.frame_color(PlayerProfile.frame_id())
		_acct_avatar_ring.add_theme_stylebox_override("panel", ToonStyle.sbox(ToonStyle.PANEL_DEEP, 23, fcol, 3))
	if _acct_name_lbl != null:
		_acct_name_lbl.text = PlayerProfile.player_name()
	if _acct_status_lbl != null:
		var ga: Node = get_node_or_null("/root/GoogleAuth")
		var linked: bool = ga != null and ga.has_method("is_linked") and bool(ga.call("is_linked"))
		if linked:
			var em: String = String(ga.email_masked) if "email_masked" in ga else "Google"
			_acct_status_lbl.text = "Google · %s" % em
			_acct_status_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.68))
		else:
			_acct_status_lbl.text = "Mode Tamu · Lv. %d" % lv_n
			_acct_status_lbl.add_theme_color_override("font_color", ToonStyle.TEXT_SOFT)
