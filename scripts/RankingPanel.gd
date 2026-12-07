extends VBoxContainer
# RankingPanel.gd — Halaman Leaderboard Season, Misi Harian, Rival (H2H) & Riwayat bergaya ToonKit cerah (selaras sub-lobby):
# - Header: tombol 3D KEMBALI (biru), plakat judul LEADERBOARD & RIVAL (biru tua bingkai emas), & tombol 3D SYNC (emas)
# - Strip Ringkasan Season: panel biru royal bingkai emas + progress bar toon menuju rank berikutnya
# - Tab Switcher 3D: LEADERBOARD · MISI HARIAN · RIVAL (H2H) · RIWAYAT memakai ToonKit.style_tab
# - Panel Daftar Utama: panel biru royal bingkai emas berisi kartu baris glossy, pil peringkat, avatar bulat, & tombol 3D

const UiTheme = preload("res://scripts/UiTheme.gd")
const AvatarCatalog = preload("res://scripts/AvatarCatalog.gd")
const PlayerProfile = preload("res://scripts/PlayerProfile.gd")
const CyberPageKit = preload("res://scripts/CyberPageKit.gd")
const ToonKit = preload("res://scripts/ToonKit.gd")
const ToonStyle = preload("res://scripts/ToonStyle.gd")
const EsportsStyle = preload("res://scripts/EsportsStyle.gd")

const GOLD: Color = ToonStyle.GOLD
const SILVER: Color = Color(0.76, 0.88, 1.0)
const BRONZE: Color = Color(0.98, 0.58, 0.22)
const EMERALD: Color = Color(0.18, 0.88, 0.44)
const CRIMSON: Color = Color(0.95, 0.28, 0.36)

const ICO_CROWN: String = "res://assets/ui/toon/icon_bp_crown.png"
const ICO_COINS: String = "res://assets/ui/toon/icon_bp_coins.png"
const ICO_GEMS: String = "res://assets/ui/toon/icon_bp_gems.png"
const ICO_CAPTURE: String = "res://assets/ui/toon/icon_rule_capture.png"
const ICO_STAR: String = "res://assets/ui/toon/icon_rule_star.png"

signal back_requested

var _season_lbl: Label = null
var _me_lbl: Label = null
var _next_tier_lbl: Label = null
var _tier_prog_bar: ToonProgressBar = null
var _stat_vals: Dictionary = {}
var _status_lbl: Label = null
var _tab_lb_btn: Button = null
var _tab_mis_btn: Button = null
var _tab_riv_btn: Button = null
var _tab_hist_btn: Button = null
var _list_box: VBoxContainer = null
var _active_tab: String = "lb" # "lb" | "missions" | "rivals" | "history"

var _last_lb_rows: Array = []
var _last_missions: Array = []
var _last_rivals: Array = []
var _last_history: Array = []

# =========================================================================
# PROGRESS BAR TOON 3D
# =========================================================================
class ToonProgressBar extends ProgressBar:
	func _init(bar_h: float = 14.0, fill_col: Color = Color(0.18, 0.88, 0.44)) -> void:
		show_percentage = false
		min_value = 0.0
		max_value = 1.0
		value = 0.0
		custom_minimum_size = Vector2(0, bar_h)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bg_sb := StyleBoxFlat.new()
		bg_sb.bg_color = ToonStyle.PANEL_DEEP
		bg_sb.set_corner_radius_all(int(bar_h * 0.5))
		bg_sb.border_color = Color(0.28, 0.56, 0.98)
		bg_sb.set_border_width_all(2)
		add_theme_stylebox_override("background", bg_sb)
		var fill_sb := StyleBoxFlat.new()
		fill_sb.bg_color = fill_col
		fill_sb.set_corner_radius_all(int(bar_h * 0.5))
		fill_sb.border_color = fill_col.lightened(0.42)
		fill_sb.border_width_top = 2
		fill_sb.border_width_bottom = 2
		add_theme_stylebox_override("fill", fill_sb)

	func set_progress(cur: float, total: float) -> void:
		max_value = maxf(0.001, total)
		value = clampf(cur, 0.0, max_value)

# =========================================================================
# LIFECYCLE & LAYOUT UTAMA
# =========================================================================
func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_connect_client()
	_build_ui()
	refresh_all()

func _connect_client() -> void:
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc == null:
		return
	if rc.has_signal("leaderboard_loaded") and not rc.leaderboard_loaded.is_connected(_on_lb_loaded):
		rc.leaderboard_loaded.connect(_on_lb_loaded)
	if rc.has_signal("missions_loaded") and not rc.missions_loaded.is_connected(_on_missions_loaded):
		rc.missions_loaded.connect(_on_missions_loaded)
	if rc.has_signal("mission_claimed") and not rc.mission_claimed.is_connected(_on_mission_claimed):
		rc.mission_claimed.connect(_on_mission_claimed)
	if rc.has_signal("sync_completed") and not rc.sync_completed.is_connected(_on_sync_completed):
		rc.sync_completed.connect(_on_sync_completed)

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

	# 1. HEADER PRO ESPORTS (KEMBALI · LEADERBOARD & RIVAL · SYNC)
	var head_panel := PanelContainer.new()
	head_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_panel.add_theme_stylebox_override("panel", EsportsStyle.header_bar_box(EsportsStyle.GOLD))
	root_vb.add_child(head_panel)

	var head := HBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 12)
	head_panel.add_child(head)

	var back_btn := Button.new()
	back_btn.text = "← KEMBALI"
	back_btn.custom_minimum_size = Vector2(132, 42)
	EsportsStyle.style_btn(back_btn, "dark", 14, 10)
	back_btn.pressed.connect(func(): back_requested.emit())
	head.add_child(back_btn)

	var title_wrap := CenterContainer.new()
	title_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var phb := HBoxContainer.new()
	phb.alignment = BoxContainer.ALIGNMENT_CENTER
	phb.add_theme_constant_override("separation", 10)
	phb.add_child(_icon_tex(ICO_CROWN, 26))
	var ttl_l := UiTheme.label("GLOBAL LEADERBOARD & RIVAL", 20, EsportsStyle.GOLD, 2)
	phb.add_child(ttl_l)
	phb.add_child(_icon_tex(ICO_STAR, 22))
	title_wrap.add_child(phb)
	head.add_child(title_wrap)

	var sync_b := Button.new()
	sync_b.text = "SYNC"
	sync_b.custom_minimum_size = Vector2(106, 42)
	EsportsStyle.style_btn(sync_b, "gold", 14, 10)
	sync_b.pressed.connect(func():
		var rc: Node = get_node_or_null("/root/RankingClient")
		if rc != null:
			if _status_lbl != null:
				_status_lbl.text = "Menyinkronkan ke server ranking..."
			if rc.has_method("flush_queue"):
				rc.flush_queue()
			if rc.has_method("fetch_leaderboard"):
				rc.fetch_leaderboard(100)
			if rc.has_method("fetch_missions"):
				rc.fetch_missions()
	)
	head.add_child(sync_b)

	# 2. STRIP RINGKASAN SEASON & PEMAIN (PRO ESPORTS)
	var info_card := PanelContainer.new()
	info_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_card.add_theme_stylebox_override("panel", EsportsStyle.panel_box(EsportsStyle.CYAN, 12, 12.0))
	root_vb.add_child(info_card)

	var info_vb := VBoxContainer.new()
	info_vb.add_theme_constant_override("separation", 6)
	info_card.add_child(info_vb)

	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 8)
	r1.alignment = BoxContainer.ALIGNMENT_CENTER
	info_vb.add_child(r1)

	r1.add_child(ToonKit.ToonPill.new("SEASON", GOLD, ToonStyle.INK_BLUE, 12))

	_season_lbl = UiTheme.label("Season: S1-2026", 15, Color(1.0, 0.90, 0.36), 4)
	_season_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_season_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r1.add_child(_season_lbl)

	_status_lbl = UiTheme.label("Data lokal siap · Klik SYNC untuk memperbarui", 12, ToonStyle.TEXT_SOFT, 2)
	r1.add_child(_status_lbl)

	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 10)
	info_vb.add_child(r2)

	_me_lbl = UiTheme.label("Prajurit · 0 PTS · XP: 0", 14, Color(1.0, 1.0, 1.0), 3)
	_me_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_me_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r2.add_child(_me_lbl)

	_next_tier_lbl = UiTheme.label("Target berikutnya: memuat...", 13, Color(0.55, 1.0, 0.68), 3)
	r2.add_child(_next_tier_lbl)

	_tier_prog_bar = ToonProgressBar.new(12.0, EMERALD)
	info_vb.add_child(_tier_prog_bar)

	# Statistik Pemain (dipindahkan dari halaman Profil ke halaman Rank)
	var stat_row := HBoxContainer.new()
	stat_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_row.add_theme_constant_override("separation", 8)
	info_vb.add_child(stat_row)
	for sp in [
		["matches", "TOTAL MAIN", Color(0.24, 0.88, 1.0)],
		["wins", "MENANG", GOLD],
		["losses", "KALAH", Color(1.0, 0.50, 0.50)],
		["wr", "WIN RATE", EMERALD],
		["xp", "TOTAL XP", Color(0.95, 0.78, 1.0)],
		["rp", "TOTAL RANK", Color(1.0, 0.84, 0.24)],
	]:
		var sk: String = String(sp[0])
		var stitle: String = String(sp[1])
		var scol: Color = sp[2] as Color
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", EsportsStyle.card_box(scol, false, false, 8, 6.0))
		var tv := VBoxContainer.new()
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_theme_constant_override("separation", 1)
		tile.add_child(tv)
		var tl := UiTheme.label(stitle, 10, ToonStyle.TEXT_SOFT, 2)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tv.add_child(tl)
		var vl := UiTheme.label("0", 16, scol, 3)
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tv.add_child(vl)
		stat_row.add_child(tile)
		_stat_vals[sk] = vl

	# 3. TAB SWITCHER 3D TOON (LEADERBOARD | MISI HARIAN | RIVAL | RIWAYAT)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	root_vb.add_child(tabs)

	_tab_lb_btn = _make_tab_btn("LEADERBOARD", "lb")
	tabs.add_child(_tab_lb_btn)

	_tab_mis_btn = _make_tab_btn("MISI HARIAN", "missions")
	tabs.add_child(_tab_mis_btn)

	_tab_riv_btn = _make_tab_btn("RIVAL (H2H)", "rivals")
	tabs.add_child(_tab_riv_btn)

	_tab_hist_btn = _make_tab_btn("RIWAYAT", "history")
	tabs.add_child(_tab_hist_btn)

	# 4. AREA DAFTAR SCROLLABLE (PRO ESPORTS)
	var list_card := PanelContainer.new()
	list_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_card.add_theme_stylebox_override("panel", EsportsStyle.panel_box(EsportsStyle.GOLD, 12, 12.0))
	root_vb.add_child(list_card)

	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.scroll_deadzone = 12
	sc.mouse_filter = Control.MOUSE_FILTER_PASS
	list_card.add_child(sc)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_list_box.add_theme_constant_override("separation", 9)
	sc.add_child(_list_box)

func _make_tab_btn(txt: String, tab_id: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 46)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func(): _set_tab(tab_id))
	return b

func _make_row_card(_bg: Color, border: Color, min_h: float = 64.0, highlight: bool = false) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, min_h)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", EsportsStyle.card_box(border, highlight, false, 10, 10.0))
	return card

func _icon_tex(path: String, sz: int) -> TextureRect:
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(sz, sz)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(path):
		tr.texture = load(path) as Texture2D
	return tr

func _make_stat_box(border: Color) -> PanelContainer:
	var cap := PanelContainer.new()
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(Color(0.04, 0.14, 0.44), 14, border, 2, 3, 2), 12.0, 5.0, 12.0, 6.0))
	return cap

func _set_tab(t: String) -> void:
	_active_tab = t
	_render_active_tab()

func refresh_all() -> void:
	_connect_client()
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc != null:
		if "active_season" in rc and _season_lbl != null:
			var st: String = String(rc.active_season_title).strip_edges() if ("active_season_title" in rc) else ""
			if st != "":
				_season_lbl.text = "Season: %s (%s)" % [st, String(rc.active_season)]
			else:
				_season_lbl.text = "Season Aktif: %s" % String(rc.active_season)
		_update_me_label()
		if rc.has_method("get_merged_leaderboard"):
			_last_lb_rows = rc.call("get_merged_leaderboard") as Array
		elif "cached_leaderboard" in rc and rc.cached_leaderboard is Array:
			_last_lb_rows = rc.cached_leaderboard
		if "daily_missions" in rc and rc.daily_missions is Array:
			_last_missions = rc.daily_missions
		if "rivals_local" in rc and rc.rivals_local is Dictionary:
			var arr: Array = []
			for k in rc.rivals_local.keys():
				if rc.rivals_local[k] is Dictionary:
					arr.append(rc.rivals_local[k])
			_last_rivals = arr
		if "match_history_local" in rc and rc.match_history_local is Array:
			_last_history = rc.match_history_local
		var is_fresh: bool = rc.has_method("is_data_fresh") and bool(rc.call("is_data_fresh", 45))
		if is_fresh:
			if _status_lbl != null:
				_status_lbl.text = "Data siap (tersinkron saat startup)"
		else:
			if rc.has_method("fetch_leaderboard"):
				rc.fetch_leaderboard(100)
			if rc.has_method("fetch_missions"):
				rc.fetch_missions()
	_render_active_tab()

func _on_lb_loaded(ok: bool, data: Dictionary) -> void:
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc != null and rc.has_method("get_merged_leaderboard"):
		_last_lb_rows = rc.call("get_merged_leaderboard") as Array
	elif data.has("leaderboard") and data["leaderboard"] is Array:
		_last_lb_rows = data["leaderboard"]
	if data.has("season") and data["season"] is Dictionary and _season_lbl != null:
		var s: Dictionary = data["season"] as Dictionary
		_season_lbl.text = "Season: %s (%s)" % [String(s.get("title", "Season")), String(s.get("season_id", ""))]
	if data.has("rivals") and data["rivals"] is Array and not (data["rivals"] as Array).is_empty():
		_last_rivals = data["rivals"]
	if _status_lbl != null:
		_status_lbl.text = "Leaderboard tersinkron ke server" if ok else "Menampilkan cache lokal (offline / belum tersinkron)"
	_update_me_label()
	if _active_tab in ["lb", "rivals"]:
		_render_active_tab()

func _on_missions_loaded(ok: bool, missions: Array, day_key: String) -> void:
	_last_missions = missions
	if _status_lbl != null:
		_status_lbl.text = "Misi Harian (%s) diperbarui" % day_key if ok else "Misi Harian lokal (%s)" % day_key
	if _active_tab == "missions":
		_render_active_tab()

func _on_mission_claimed(ok: bool, mission_id: String, rxp: int, rrp: int) -> void:
	if _status_lbl != null:
		var rp_part: String = (", +%d PTS" % rrp) if rrp > 0 else ""
		_status_lbl.text = ("Hadiah misi %s diklaim (+%d XP%s)!" % [mission_id, rxp, rp_part]) if ok else "Gagal mengklaim hadiah misi"
	if ok:
		ToonKit.spawn_reward_burst(self, size * 0.5, ICO_COINS if rrp <= 0 else ICO_GEMS, 9)
	_update_me_label()
	_render_active_tab()

func _on_sync_completed(ok: bool, info: Dictionary) -> void:
	if _status_lbl != null:
		if ok:
			_status_lbl.text = "Hasil pertandingan berhasil dikirim ke server ranking"
		else:
			var p: int = int(info.get("pending", 0))
			_status_lbl.text = "Tersimpan lokal (%d antrean menunggu koneksi)" % p
	_update_me_label()

func _update_me_label() -> void:
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc != null and _me_lbl != null:
		var q_cnt: int = rc.pending_queue.size() if ("pending_queue" in rc and rc.pending_queue is Array) else 0
		var lv_n: int = int(rc.get_player_level()) if rc.has_method("get_player_level") else 1
		var tier_txt: String = String(rc.tier).strip_edges()
		if tier_txt == "":
			tier_txt = "Prajurit"
		_me_lbl.text = "%s · Lv.%d · %s (%d PTS) · XP: %d · Antrean: %d" % [
			String(rc.nickname), lv_n, tier_txt, int(rc.rank_points), int(rc.local_xp), q_cnt
		]
		if rc.has_method("next_tier_info"):
			var nti: Dictionary = rc.next_tier_info(int(rc.rank_points))
			if _tier_prog_bar != null:
				_tier_prog_bar.set_progress(float(nti.get("ratio", 0.0)), 1.0)
			if _next_tier_lbl != null:
				if bool(nti.get("is_max", false)):
					_next_tier_lbl.text = "Puncak Rank Tercapai: RAJA (%d PTS)" % int(rc.rank_points)
				else:
					var next_t: String = String(nti.get("next_tier", ""))
					var rem_rp: int = int(nti.get("remaining_rp", 0))
					_next_tier_lbl.text = "Target berikutnya: %s (+%d PTS lagi)" % [next_t, rem_rp]
		var t_m: int = int(rc.local_matches) if "local_matches" in rc else 0
		var t_w: int = int(rc.local_wins) if "local_wins" in rc else 0
		var t_l: int = maxi(0, t_m - t_w)
		var wr_pct: int = int(round(100.0 * float(t_w) / float(t_m))) if t_m > 0 else 0
		var t_xp: int = int(rc.local_xp) if "local_xp" in rc else 0
		var t_rp: int = int(rc.rank_points) if "rank_points" in rc else 0
		var vals: Dictionary = {
			"matches": str(t_m),
			"wins": str(t_w),
			"losses": str(t_l),
			"wr": "%d%%" % wr_pct,
			"xp": str(t_xp),
			"rp": str(t_rp),
		}
		for k in vals.keys():
			var lb: Label = _stat_vals.get(k, null) as Label
			if lb != null:
				lb.text = String(vals[k])

func _render_active_tab() -> void:
	if _tab_lb_btn != null:
		EsportsStyle.style_tab(_tab_lb_btn, _active_tab == "lb", EsportsStyle.GOLD, 14)
	if _tab_mis_btn != null:
		EsportsStyle.style_tab(_tab_mis_btn, _active_tab == "missions", EsportsStyle.EMERALD, 14)
	if _tab_riv_btn != null:
		EsportsStyle.style_tab(_tab_riv_btn, _active_tab == "rivals", EsportsStyle.MAGENTA, 14)
	if _tab_hist_btn != null:
		EsportsStyle.style_tab(_tab_hist_btn, _active_tab == "history", EsportsStyle.CYAN, 14)

	if _list_box == null:
		return
	for ch in _list_box.get_children():
		ch.queue_free()

	if _active_tab == "lb":
		_render_leaderboard()
	elif _active_tab == "missions":
		_render_missions()
	elif _active_tab == "rivals":
		_render_rivals()
	else:
		_render_history()

func _add_leaderboard_row(d: Dictionary, rank_num: int, is_me: bool, badge_override: String = "") -> void:
	var row_pid: String = String(d.get("player_id", "")).strip_edges()
	var nm: String = String(d.get("nickname", row_pid if row_pid != "" else "Player"))
	var tr: String = String(d.get("tier", "Prajurit"))
	var rp: int = int(d.get("rank_points", 100))
	var w: int = int(d.get("wins", 0))
	var m_cnt: int = int(d.get("matches_played", 0))
	var xp: int = int(d.get("total_xp", 0))
	var m_idx: int = CyberPageKit.major_index_for_rp(rp)

	var is_top3: bool = (rank_num > 0 and rank_num <= 3)
	var border_col: Color = GOLD if (rank_num == 1 or is_me) else (SILVER if rank_num == 2 else (BRONZE if rank_num == 3 else ToonStyle.PANEL_LIGHT))
	var bg_col: Color = Color(0.11, 0.28, 0.72) if (is_me or rank_num == 1) else ToonStyle.PANEL_DEEP
	var card := _make_row_card(bg_col, border_col, 68.0, is_top3 or is_me)
	_list_box.add_child(card)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_theme_constant_override("separation", 12)
	card.add_child(hb)

	# 1. Pil Peringkat (#1 emas, #2 perak, #3 perunggu, lainnya biru)
	var rank_txt: String = badge_override if badge_override != "" else ("#%d" % rank_num)
	var badge_bg: Color = GOLD if (rank_num == 1 or is_me) else (SILVER if rank_num == 2 else (BRONZE if rank_num == 3 else ToonStyle.kind_color("blue")))
	var badge_fg: Color = ToonStyle.INK_BLUE if (badge_bg == GOLD or badge_bg == SILVER) else Color(1.0, 1.0, 1.0)
	var rank_pill := ToonKit.ToonPill.new(rank_txt, badge_bg, badge_fg, 15)
	rank_pill.custom_minimum_size = Vector2(58, 36)
	hb.add_child(rank_pill)
	if rank_num == 1:
		hb.add_child(_icon_tex(ICO_CROWN, 28))

	# 2. Avatar Bulat
	var av_id: String = String(d.get("avatar_id", "av_01"))
	var fr_id: String = String(d.get("frame_id", "cyan"))
	var av_ring := PanelContainer.new()
	av_ring.custom_minimum_size = Vector2(46, 46)
	av_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av_ring.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var av_sb := StyleBoxFlat.new()
	av_sb.bg_color = ToonStyle.PANEL_DEEP
	av_sb.set_corner_radius_all(23)
	av_sb.border_color = GOLD if is_me else AvatarCatalog.frame_color(fr_id)
	av_sb.set_border_width_all(3)
	av_ring.add_theme_stylebox_override("panel", av_sb)
	hb.add_child(av_ring)
	var av_tex := TextureRect.new()
	av_tex.texture = AvatarCatalog.load_avatar(av_id)
	av_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	av_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	av_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	av_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	av_ring.add_child(av_tex)

	# 3. Emblem Rank PNG
	var emb_ico := TextureRect.new()
	emb_ico.texture = CyberPageKit.rank_texture(m_idx)
	emb_ico.custom_minimum_size = Vector2(40, 40)
	emb_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	emb_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emb_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(emb_ico)

	# 4. Nama & Tier (bebas simbol tofu)
	var nv := VBoxContainer.new()
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nv.alignment = BoxContainer.ALIGNMENT_CENTER
	nv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nv.add_theme_constant_override("separation", 2)
	hb.add_child(nv)

	var name_row := HBoxContainer.new()
	name_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_theme_constant_override("separation", 8)
	nv.add_child(name_row)

	var nm_col: Color = Color(1.0, 0.92, 0.36) if is_me else Color(1.0, 1.0, 1.0)
	var name_l := UiTheme.label(nm, 16, nm_col, 4)
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_row.add_child(name_l)

	if is_me:
		name_row.add_child(ToonKit.ToonPill.new("KAMU", GOLD, ToonStyle.INK_BLUE, 11))

	var role_txt: String = "  ·  AKUN KAMU" if is_me else ""
	var tier_l := UiTheme.label("%s  ·  Tier %d%s" % [tr, m_idx + 1, role_txt], 12, border_col.lightened(0.24), 2)
	tier_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tier_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nv.add_child(tier_l)

	# 5. Pil Statistik Kanan
	var cap := _make_stat_box(border_col)
	hb.add_child(cap)
	var sv := VBoxContainer.new()
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sv.add_theme_constant_override("separation", 1)
	cap.add_child(sv)

	var rp_l := UiTheme.label("%d PTS" % rp, 15, Color(1.0, 0.88, 0.30), 3)
	rp_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rp_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sv.add_child(rp_l)
	var rchg: int = int(d.get("rank_change", 0))
	var chg_txt: String = ("  ·  +%d" % rchg) if rchg > 0 else (("  ·  -%d" % absi(rchg)) if rchg < 0 else "")
	var sub_col: Color = Color(0.55, 1.0, 0.68) if rchg > 0 else (Color(1.0, 0.56, 0.62) if rchg < 0 else ToonStyle.TEXT_SOFT)
	var sub_l := UiTheme.label("%dW/%dM · %d XP%s" % [w, m_cnt, xp, chg_txt], 11, sub_col, 2)
	sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sub_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sv.add_child(sub_l)

func _render_leaderboard() -> void:
	var rc_me: Node = get_node_or_null("/root/RankingClient")
	var my_pid: String = String(rc_me.player_id) if (rc_me != null and "player_id" in rc_me) else ""
	var me_found: bool = false

	if _last_lb_rows.is_empty():
		var empty_l := UiTheme.label("Belum ada data peringkat global di season ini.", 14, EsportsStyle.TEXT_MUTED, 2)
		empty_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_list_box.add_child(empty_l)
	else:
		# Podium TOP 3 Pro Esports (#2 Perak kiri, #1 Emas tengah, #3 Perunggu kanan)
		var podium_count: int = mini(3, _last_lb_rows.size())
		if podium_count >= 1:
			var pod_row := HBoxContainer.new()
			pod_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pod_row.alignment = BoxContainer.ALIGNMENT_CENTER
			pod_row.add_theme_constant_override("separation", 10)
			_list_box.add_child(pod_row)
			var pod_order: Array = [1, 0, 2] if podium_count >= 3 else ([0, 1] if podium_count == 2 else [0])
			for idx_v in pod_order:
				var idx: int = int(idx_v)
				if idx >= _last_lb_rows.size() or not (_last_lb_rows[idx] is Dictionary):
					continue
				var pd: Dictionary = _last_lb_rows[idx] as Dictionary
				var rk: int = int(pd.get("rank", idx + 1))
				var rpid: String = String(pd.get("player_id", "")).strip_edges()
				var pis_me: bool = (my_pid != "" and rpid == my_pid)
				if pis_me:
					me_found = true
				pod_row.add_child(_make_podium_card(pd, rk, pis_me))

		for i in range(podium_count, _last_lb_rows.size()):
			var r: Variant = _last_lb_rows[i]
			if not (r is Dictionary):
				continue
			var d: Dictionary = r as Dictionary
			var rank_num: int = int(d.get("rank", i + 1))
			var row_pid: String = String(d.get("player_id", "")).strip_edges()
			var is_me: bool = (my_pid != "" and row_pid == my_pid)
			if is_me:
				me_found = true
			_add_leaderboard_row(d, rank_num, is_me)

	if not me_found and rc_me != null:
		if not _last_lb_rows.is_empty():
			var div_l := UiTheme.label("· · ·  POSISI KAMU  · · ·", 12, Color(1.0, 0.90, 0.36), 3)
			div_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			div_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_list_box.add_child(div_l)
		var my_nm: String = String(rc_me.nickname).strip_edges() if ("nickname" in rc_me) else ""
		if my_nm == "":
			my_nm = PlayerProfile.player_name()
		var my_tier: String = String(rc_me.tier) if ("tier" in rc_me) else "Belum Berperingkat"
		var my_row: Dictionary = {
			"player_id": my_pid,
			"nickname": my_nm,
			"avatar_id": String(rc_me.avatar_id) if ("avatar_id" in rc_me) else PlayerProfile.avatar_id(),
			"frame_id": String(rc_me.frame_id) if ("frame_id" in rc_me) else PlayerProfile.frame_id(),
			"rank_points": int(rc_me.rank_points) if ("rank_points" in rc_me) else 0,
			"tier": my_tier,
			"wins": int(rc_me.local_wins) if ("local_wins" in rc_me) else 0,
			"matches_played": int(rc_me.local_matches) if ("local_matches" in rc_me) else 0,
			"total_xp": int(rc_me.local_xp) if ("local_xp" in rc_me) else 0,
			"rank_change": 0,
		}
		var my_tier_lo: String = my_tier.strip_edges().to_lower()
		var is_unranked: bool = (my_tier_lo == "unranked" or my_tier_lo == "belum berperingkat")
		var fallback_rank: int = _last_lb_rows.size() + 1
		_add_leaderboard_row(my_row, 0 if is_unranked else fallback_rank, true, "--" if is_unranked else ("#%d" % fallback_rank))

func _make_podium_card(d: Dictionary, rank_num: int, is_me: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 142 if rank_num == 1 else 124)
	card.size_flags_vertical = Control.SIZE_SHRINK_END
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", EsportsStyle.podium_box(rank_num))

	var col: Color = EsportsStyle.GOLD if rank_num == 1 else (EsportsStyle.SILVER if rank_num == 2 else EsportsStyle.BRONZE)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)

	var top_hb := HBoxContainer.new()
	top_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	top_hb.add_theme_constant_override("separation", 5)
	vb.add_child(top_hb)
	if rank_num == 1:
		top_hb.add_child(_icon_tex(ICO_CROWN, 18))
	else:
		top_hb.add_child(_icon_tex(ICO_STAR, 14))
	var top_l := UiTheme.label(("#1 CHAMPION" if rank_num == 1 else ("#2 RUNNER UP" if rank_num == 2 else "#3 BRONZE")), 12 if rank_num == 1 else 11, col, 2)
	top_hb.add_child(top_l)

	# Avatar bulat + Emblem Tier di tengah podium
	var mid_hb := HBoxContainer.new()
	mid_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_hb.add_theme_constant_override("separation", 8)
	vb.add_child(mid_hb)

	var av_sz: int = 44 if rank_num == 1 else 36
	var av_ring := PanelContainer.new()
	av_ring.custom_minimum_size = Vector2(av_sz, av_sz)
	av_ring.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	av_ring.add_theme_stylebox_override("panel", EsportsStyle.card_box(col, true, false, int(av_sz * 0.5), 0.0))
	var av_tex := TextureRect.new()
	av_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	av_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	av_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var av_id: String = String(d.get("avatar_id", "av_01"))
	var av_t: Texture2D = AvatarCatalog.load_avatar(av_id)
	if av_t != null:
		av_tex.texture = av_t
	av_ring.add_child(av_tex)
	mid_hb.add_child(av_ring)

	var rp: int = int(d.get("rank_points", 0))
	var tier_s: String = String(d.get("tier", "Prajurit"))
	var rk_tex := TextureRect.new()
	rk_tex.custom_minimum_size = Vector2(36 if rank_num == 1 else 30, 36 if rank_num == 1 else 30)
	rk_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rk_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rk_tex.texture = CyberPageKit.rank_texture(CyberPageKit.major_index_for_rp(rp))
	mid_hb.add_child(rk_tex)

	var nm: String = String(d.get("nickname", "Pemain")).strip_edges()
	if nm == "":
		nm = "Pemain"
	if is_me:
		nm += " (KAMU)"
	var nm_l := UiTheme.label(nm, 15 if rank_num == 1 else 13, EsportsStyle.TEXT_PRIMARY, 2)
	nm_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	vb.add_child(nm_l)

	var wins: int = int(d.get("wins", 0))
	var mp: int = int(d.get("matches_played", 0))
	var rp_l := UiTheme.label("%d PTS · %s · %dW/%dM" % [rp, tier_s.to_upper(), wins, mp], 11, col.lightened(0.15), 1)
	rp_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(rp_l)
	return card

func _render_missions() -> void:
	if _last_missions.is_empty():
		var empty_l := UiTheme.label("Belum ada misi harian untuk hari ini.", 14, ToonStyle.TEXT_SOFT, 3)
		_list_box.add_child(empty_l)
		return
	for m in _last_missions:
		if not (m is Dictionary):
			continue
		var d: Dictionary = m as Dictionary
		var mid: String = String(d.get("mission_id", ""))
		var title: String = String(d.get("title", "Misi"))
		var prog: int = int(d.get("progress", 0))
		var tgt: int = maxi(1, int(d.get("target", 1)))
		var rxp: int = int(d.get("reward_xp", 50))
		var rrp: int = int(d.get("reward_rp", 0))
		var claimed: bool = int(d.get("claimed", 0)) == 1
		var done: bool = prog >= tgt
		var ready: bool = done and not claimed

		var border_col: Color = EMERALD if ready else (GOLD if done else ToonStyle.PANEL_LIGHT)
		var card := _make_row_card(ToonStyle.PANEL_DEEP, border_col, 74.0, ready)
		_list_box.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(hb)

		var tag_col: Color = EMERALD if done else ToonStyle.kind_color("blue")
		var tag_txt: String = "SIAP" if ready else ("OK" if claimed else "MISI")
		var tag_pill := ToonKit.ToonPill.new(tag_txt, tag_col, Color(1.0, 1.0, 1.0), 12)
		tag_pill.custom_minimum_size = Vector2(58, 34)
		hb.add_child(tag_pill)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 5)
		hb.add_child(vb)

		var tl := UiTheme.label(title, 15, Color(1.0, 1.0, 1.0), 4)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		vb.add_child(tl)

		var m_bar := ToonProgressBar.new(12.0, EMERALD if done else ToonStyle.PANEL_LIGHT)
		m_bar.set_progress(float(mini(prog, tgt)), float(tgt))
		vb.add_child(m_bar)

		var rew_cap := _make_stat_box(GOLD)
		hb.add_child(rew_cap)
		var rhb := HBoxContainer.new()
		rhb.alignment = BoxContainer.ALIGNMENT_CENTER
		rhb.add_theme_constant_override("separation", 6)
		rew_cap.add_child(rhb)
		rhb.add_child(_icon_tex(ICO_GEMS if rrp > 0 else ICO_COINS, 24))
		var rtv := VBoxContainer.new()
		rtv.alignment = BoxContainer.ALIGNMENT_CENTER
		rtv.add_theme_constant_override("separation", 0)
		rhb.add_child(rtv)
		rtv.add_child(UiTheme.label("+%d XP" % rxp, 13, Color(1.0, 0.90, 0.36), 3))
		if rrp > 0:
			rtv.add_child(UiTheme.label("+%d PTS" % rrp, 11, ToonStyle.TEXT_SOFT, 2))

		if claimed:
			hb.add_child(ToonKit.done_btn("DIKLAIM", 14, Vector2(120, 44)))
		elif done:
			var mid_cap: String = mid
			var claim_b: Button = ToonKit.btn("KLAIM", "green", 14, Vector2(120, 44))
			claim_b.pressed.connect(func():
				var rc: Node = get_node_or_null("/root/RankingClient")
				if rc != null and rc.has_method("claim_mission"):
					rc.claim_mission(mid_cap)
			)
			hb.add_child(claim_b)
		else:
			var pr_b: Button = ToonKit.btn("%d / %d" % [prog, tgt], "slate", 14, Vector2(120, 44))
			pr_b.disabled = true
			hb.add_child(pr_b)

func _render_rivals() -> void:
	if _last_rivals.is_empty():
		var empty_l := UiTheme.label("Belum ada rekam jejak pertemuan (head-to-head) dengan player lain.", 14, ToonStyle.TEXT_SOFT, 3)
		_list_box.add_child(empty_l)
		return
	for rv in _last_rivals:
		if not (rv is Dictionary):
			continue
		var d: Dictionary = rv as Dictionary
		var opp_nm: String = String(d.get("opponent_name", d.get("opponent_id", "Rival")))
		var w: int = int(d.get("wins", 0))
		var l: int = int(d.get("losses", 0))
		var k_on: int = int(d.get("kills_on_opp", 0))
		var d_by: int = int(d.get("deaths_by_opp", 0))

		var card := _make_row_card(ToonStyle.PANEL_DEEP, BRONZE if w >= l else CRIMSON, 64.0, w > l)
		_list_box.add_child(card)
		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)

		hb.add_child(_icon_tex(ICO_CAPTURE, 32))
		var vs_pill := ToonKit.ToonPill.new("H2H", ToonStyle.kind_color("orange"), Color(1.0, 1.0, 1.0), 13)
		vs_pill.custom_minimum_size = Vector2(54, 32)
		hb.add_child(vs_pill)

		var nm_l := UiTheme.label("vs %s" % opp_nm, 16, Color(1.0, 1.0, 1.0), 4)
		nm_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		nm_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(nm_l)

		var cap := _make_stat_box(GOLD if w >= l else CRIMSON)
		hb.add_child(cap)
		var rec_l := UiTheme.label("W %d - L %d  ·  Tendang %d / %d" % [w, l, k_on, d_by], 13, Color(1.0, 0.90, 0.36), 3)
		cap.add_child(rec_l)

func _render_history() -> void:
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc != null and "match_history_local" in rc and rc.match_history_local is Array:
		_last_history = rc.match_history_local
	if _last_history.is_empty():
		var empty_l := UiTheme.label("Belum ada riwayat pertandingan tercatat.", 14, ToonStyle.TEXT_SOFT, 3)
		_list_box.add_child(empty_l)
		return
	for item in _last_history:
		if not (item is Dictionary):
			continue
		var d: Dictionary = item as Dictionary
		var won: bool = bool(d.get("won", false))
		var mode_s: String = String(d.get("mode", "ludo")).to_upper()
		var map_s: String = String(d.get("map_id", "candy_lollipop"))
		var xp_d: int = int(d.get("xp_delta", 0))
		var rp_d: int = int(d.get("rp_delta", 0))
		var vp_d: int = int(d.get("vp_delta", 0))
		var k_n: int = int(d.get("kills", 0))
		var b_n: int = int(d.get("bases_destroyed", 0))
		var is_mvp: bool = bool(d.get("mvp", false))

		var res_col: Color = EMERALD if won else CRIMSON
		var card := _make_row_card(ToonStyle.PANEL_DEEP, res_col, 68.0, won)
		_list_box.add_child(card)
		var hb := HBoxContainer.new()
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_theme_constant_override("separation", 12)
		card.add_child(hb)

		var res_pill := ToonKit.ToonPill.new("WIN" if won else "LOSS", res_col, Color(1.0, 1.0, 1.0), 13)
		res_pill.custom_minimum_size = Vector2(64, 34)
		hb.add_child(res_pill)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)

		var title_row := HBoxContainer.new()
		title_row.alignment = BoxContainer.ALIGNMENT_BEGIN
		title_row.add_theme_constant_override("separation", 8)
		vb.add_child(title_row)

		var tl := UiTheme.label("%s · %s" % [mode_s, map_s], 15, Color(1.0, 1.0, 1.0), 4)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title_row.add_child(tl)

		if is_mvp:
			title_row.add_child(_icon_tex(ICO_STAR, 20))
			title_row.add_child(ToonKit.ToonPill.new("MVP", GOLD, ToonStyle.INK_BLUE, 11))

		var sub_s: String = "Tendang %d · Finish %d" % [k_n, b_n]
		var sl := UiTheme.label(sub_s, 12, ToonStyle.TEXT_SOFT, 2)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		vb.add_child(sl)

		var cap := _make_stat_box(GOLD if won else CRIMSON)
		hb.add_child(cap)
		var delta_s: String = "+%d XP · %s%d PTS · +%d VP" % [xp_d, "+" if rp_d >= 0 else "", rp_d, vp_d]
		cap.add_child(UiTheme.label(delta_s, 12, Color(1.0, 0.90, 0.36), 2))

func open_missions_tab() -> void:
	_set_tab("missions")
	refresh_all()
