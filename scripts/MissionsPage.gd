extends VBoxContainer
# MissionsPage.gd — Halaman Battle Pass & Misi Harian bergaya ToonKit cerah (selaras sub-lobby):
# - Header: tombol 3D KEMBALI (biru), plakat judul BATTLE PASS & MISI (bingkai emas), pil reset, KLAIM SEMUA, & REFRESH
# - Track Season Battle Pass: panel biru royal bingkai emas + kartu level emas + 8 kartu tier horizontal
# - Panel Misi Harian Aktif: panel biru royal bingkai emas + daftar kartu misi glossy, progress bar, & tombol 3D

const UiTheme = preload("res://scripts/UiTheme.gd")
const ToonKit = preload("res://scripts/ToonKit.gd")
const ToonStyle = preload("res://scripts/ToonStyle.gd")

const GOLD: Color = ToonStyle.GOLD
const AMBER: Color = Color(1.0, 0.62, 0.10)
const EMERALD: Color = Color(0.18, 0.88, 0.44)
const CRIMSON: Color = Color(0.95, 0.28, 0.36)

signal back_requested

var _daily_reset_lbl: Label = null
var _claim_all_btn: Button = null
var _pass_lv_lbl: Label = null
var _pass_xp_lbl: Label = null
var _bp_bar: ToonProgressBar = null
var _timer_lbl: Label = null
var _bp_scroll: ScrollContainer = null
var _bp_nodes_row: HBoxContainer = null
var _missions_hdr_lbl: Label = null
var _missions_reset_lbl: Label = null
var _status_lbl: Label = null
var _list_scroll: ScrollContainer = null
var _list_box: VBoxContainer = null
var _countdown_timer: Timer = null
var _last_missions: Array = []
var _claiming_all: bool = false

const BP_TIER_STYLE: Array = [
	{"badge": "2x",  "tag": "2x KLAIM",   "col": Color(0.16, 0.64, 0.98)},
	{"badge": "3x",  "tag": "3x KLAIM",   "col": Color(0.18, 0.88, 0.44)},
	{"badge": "3x",  "tag": "3x KLAIM",   "col": Color(1.00, 0.78, 0.18)},
	{"badge": "3x",  "tag": "3x KLAIM",   "col": Color(0.98, 0.52, 0.14)},
	{"badge": "1x",  "tag": "1.0x KLAIM", "col": Color(0.95, 0.28, 0.36)},
	{"badge": "5x",  "tag": "5x KLAIM",   "col": Color(0.16, 0.74, 0.98)},
	{"badge": "5x",  "tag": "5x KLAIM",   "col": Color(0.62, 0.36, 0.98)},
	{"badge": "10x", "tag": "10x KLAIM",  "col": Color(1.00, 0.78, 0.18)},
]

class ToonProgressBar extends ProgressBar:
	func _init(bar_h: float = 13.0, fill_col: Color = Color(0.18, 0.88, 0.44)) -> void:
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
	if rc.has_signal("missions_loaded") and not rc.missions_loaded.is_connected(_on_missions_loaded):
		rc.missions_loaded.connect(_on_missions_loaded)
	if rc.has_signal("mission_claimed") and not rc.mission_claimed.is_connected(_on_mission_claimed):
		rc.mission_claimed.connect(_on_mission_claimed)
	if rc.has_signal("leaderboard_loaded") and not rc.leaderboard_loaded.is_connected(_on_leaderboard_synced):
		rc.leaderboard_loaded.connect(_on_leaderboard_synced)

func _on_leaderboard_synced(_ok: bool, _data: Dictionary) -> void:
	var rc: Node = get_node_or_null("/root/RankingClient")
	var xp: int = int(rc.local_xp) if (rc != null and "local_xp" in rc) else 0
	_refresh_bp_track(xp)

func _scroll_bp(delta: int) -> void:
	if _bp_scroll == null:
		return
	var target: int = maxi(0, _bp_scroll.scroll_horizontal + delta)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_bp_scroll, "scroll_horizontal", target, 0.22)

func _make_info_pill(txt: String, bg: Color, border: Color, fs: int = 12) -> Array:
	var pc := PanelContainer.new()
	pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pc.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(bg, 16, border, 2, 4, 3), 12.0, 5.0, 12.0, 6.0))
	var lb := UiTheme.label(txt, fs, Color(1.0, 1.0, 1.0), 3)
	pc.add_child(lb)
	return [pc, lb]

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
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 10)
	root_vb.add_child(head)

	var back_btn: Button = ToonKit.btn("KEMBALI", "blue", 15, Vector2(138, 48))
	back_btn.pressed.connect(func(): back_requested.emit())
	head.add_child(back_btn)

	var title_wrap := CenterContainer.new()
	title_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_wrap.add_child(ToonKit.title_plate("BATTLE PASS & MISI", 22))
	head.add_child(title_wrap)

	var right_hb := HBoxContainer.new()
	right_hb.alignment = BoxContainer.ALIGNMENT_END
	right_hb.add_theme_constant_override("separation", 8)
	head.add_child(right_hb)

	var dr_pair: Array = _make_info_pill("Reset: --j --m", ToonStyle.PANEL_DEEP, GOLD, 12)
	_daily_reset_lbl = dr_pair[1]
	right_hb.add_child(dr_pair[0])

	_claim_all_btn = ToonKit.btn("KLAIM SEMUA", "green", 14, Vector2(148, 46))
	_claim_all_btn.visible = false
	_claim_all_btn.pressed.connect(_on_claim_all_pressed)
	right_hb.add_child(_claim_all_btn)

	var sync_b: Button = ToonKit.btn("REFRESH", "gold", 15, Vector2(124, 48))
	sync_b.pressed.connect(func():
		var rc: Node = get_node_or_null("/root/RankingClient")
		if rc != null:
			if _status_lbl != null:
				_status_lbl.text = "Menyinkronkan Pass & Misi..."
			if rc.has_method("flush_queue"):
				rc.flush_queue()
			if rc.has_method("fetch_missions"):
				rc.fetch_missions()
	)
	right_hb.add_child(sync_b)

	_countdown_timer = Timer.new()
	_countdown_timer.wait_time = 30.0
	_countdown_timer.autostart = true
	_countdown_timer.timeout.connect(_update_timers)
	add_child(_countdown_timer)

	# 2. TRACK SEASON BATTLE PASS (PANEL BIRU ROYAL BINGKAI EMAS)
	var bp_frame := PanelContainer.new()
	bp_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bp_frame.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_BLUE, 24, GOLD, 4, 6, 8), 12.0, 10.0, 12.0, 12.0))
	root_vb.add_child(bp_frame)

	var bp_hb := HBoxContainer.new()
	bp_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bp_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	bp_hb.add_theme_constant_override("separation", 8)
	bp_frame.add_child(bp_hb)

	var arr_l: Button = ToonKit.btn("<", "blue", 18, Vector2(40, 56))
	arr_l.pressed.connect(func(): _scroll_bp(-240))
	bp_hb.add_child(arr_l)

	# Kartu Level Emas Kiri
	var lv_box := PanelContainer.new()
	lv_box.custom_minimum_size = Vector2(210, 152)
	lv_box.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_DEEP, 20, GOLD, 3, 5, 6), 14.0, 10.0, 14.0, 10.0))
	bp_hb.add_child(lv_box)

	var lv_vb := VBoxContainer.new()
	lv_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	lv_vb.add_theme_constant_override("separation", 5)
	lv_box.add_child(lv_vb)

	var bp_pill := ToonKit.ToonPill.new("SEASON PASS", GOLD, ToonStyle.INK_BLUE, 11)
	bp_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lv_vb.add_child(bp_pill)

	_pass_lv_lbl = UiTheme.label("Lv. 1", 34, Color(1.0, 0.94, 0.56), 6)
	lv_vb.add_child(_pass_lv_lbl)

	_bp_bar = ToonProgressBar.new(12.0, GOLD)
	lv_vb.add_child(_bp_bar)

	_pass_xp_lbl = UiTheme.label("0 / 100 XP (0%)", 12, Color(1.0, 1.0, 1.0), 3)
	lv_vb.add_child(_pass_xp_lbl)

	_timer_lbl = UiTheme.label("Super Pass Sudah Aktif", 11, Color(1.0, 0.88, 0.44), 2)
	lv_vb.add_child(_timer_lbl)

	# Scrollbar Horizontal 8 Kartu Tier
	_bp_scroll = ScrollContainer.new()
	_bp_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bp_scroll.custom_minimum_size = Vector2(0, 152)
	_bp_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_bp_scroll.scroll_deadzone = 12
	_bp_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	bp_hb.add_child(_bp_scroll)

	_bp_nodes_row = HBoxContainer.new()
	_bp_nodes_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bp_nodes_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bp_nodes_row.add_theme_constant_override("separation", 8)
	_bp_scroll.add_child(_bp_nodes_row)

	var arr_r: Button = ToonKit.btn(">", "blue", 18, Vector2(40, 56))
	arr_r.pressed.connect(func(): _scroll_bp(240))
	bp_hb.add_child(arr_r)

	# 3. PANEL MISI HARIAN AKTIF (PANEL BIRU ROYAL BINGKAI EMAS)
	var list_card := PanelContainer.new()
	list_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_card.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_BLUE, 26, GOLD, 4, 6, 10), 14.0, 12.0, 14.0, 14.0))
	root_vb.add_child(list_card)

	var list_vb := VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 10)
	list_card.add_child(list_vb)

	var m_hdr := HBoxContainer.new()
	m_hdr.add_theme_constant_override("separation", 10)
	m_hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	list_vb.add_child(m_hdr)

	var hdr_pill: Array = _make_info_pill("MISI HARIAN AKTIF", ToonStyle.PANEL_DEEP, GOLD, 15)
	_missions_hdr_lbl = hdr_pill[1]
	_missions_hdr_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36))
	m_hdr.add_child(hdr_pill[0])

	var mr_pair: Array = _make_info_pill("SELESAI DALAM: --j --m", ToonStyle.PANEL_DEEP, ToonStyle.PANEL_LIGHT, 12)
	_missions_reset_lbl = mr_pair[1]
	m_hdr.add_child(mr_pair[0])

	var sp_hdr := Control.new()
	sp_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_hdr.add_child(sp_hdr)

	_status_lbl = UiTheme.label("Selesaikan misi untuk naikkan Level Pass & XP!", 12, Color(0.68, 1.0, 0.78), 3)
	m_hdr.add_child(_status_lbl)

	_list_scroll = ScrollContainer.new()
	_list_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_list_scroll.scroll_deadzone = 12
	_list_scroll.follow_focus = false
	list_vb.add_child(_list_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_list_box.add_theme_constant_override("separation", 9)
	_list_scroll.add_child(_list_box)

func _make_scroll_friendly(node: Node) -> void:
	if node is BaseButton:
		var bb := node as BaseButton
		bb.mouse_filter = Control.MOUSE_FILTER_IGNORE if bb.disabled else Control.MOUSE_FILTER_PASS
	elif node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for ch in node.get_children():
		_make_scroll_friendly(ch)

func _level_progress_from_xp(total_xp: int) -> Dictionary:
	var lv: int = 1
	var req: int = 100
	var rem: int = maxi(0, total_xp)
	while rem >= req and lv < 999:
		rem -= req
		lv += 1
		req += 50
	return {"level": lv, "in_lv": rem, "req": req}

func _mission_visual(mid: String, title: String) -> Dictionary:
	var s: String = (mid + " " + title).to_lower()
	if s.contains("win") or s.contains("menang"):
		return {"tag": "WIN", "col": GOLD}
	if s.contains("destroy") or s.contains("markas") or s.contains("boss") or s.contains("obj"):
		return {"tag": "OBJ", "col": AMBER}
	if s.contains("elim") or s.contains("kill") or s.contains("kalah") or s.contains("unit"):
		return {"tag": "KO", "col": Color(0.16, 0.72, 0.98)}
	return {"tag": "MISI", "col": ToonStyle.kind_color("blue")}

func _update_timers() -> void:
	var wib_sec: int = int(Time.get_unix_time_from_system()) + 7 * 3600
	var sec_in_day: int = posmod(wib_sec, 86400)
	var rem_s: int = maxi(0, 86400 - sec_in_day)
	var hrs: int = rem_s / 3600
	var mins: int = (rem_s % 3600) / 60
	if _daily_reset_lbl != null:
		_daily_reset_lbl.text = "Reset: %dj %02dm" % [hrs, mins]
	if _missions_reset_lbl != null:
		_missions_reset_lbl.text = "SELESAI DALAM: %dj %02dm" % [hrs, mins]

	if _timer_lbl != null:
		var rc: Node = get_node_or_null("/root/RankingClient")
		if rc != null and rc.has_method("season_remaining_text"):
			var s_rem: String = String(rc.season_remaining_text())
			_timer_lbl.text = ("Season: %s" % s_rem) if s_rem != "" else "Super Pass Sudah Aktif"
		else:
			_timer_lbl.text = "Super Pass Sudah Aktif"

func _refresh_bp_track(xp: int) -> void:
	var lp: Dictionary = _level_progress_from_xp(xp)
	var lv_n: int = int(lp["level"])
	var in_lv: int = int(lp["in_lv"])
	var req_lv: int = maxi(1, int(lp["req"]))
	var pct_lv: int = clampi(int(round(float(in_lv) * 100.0 / float(req_lv))), 0, 100)

	if _pass_lv_lbl != null:
		_pass_lv_lbl.text = "Lv. %d" % lv_n
	if _pass_xp_lbl != null:
		_pass_xp_lbl.text = "%d / %d XP (%d%%)" % [in_lv, req_lv, pct_lv]
	if _bp_bar != null:
		_bp_bar.set_progress(float(in_lv), float(req_lv))
	_update_timers()

	if _bp_nodes_row == null:
		return
	for ch in _bp_nodes_row.get_children():
		ch.queue_free()

	var start_lv: int = maxi(1, lv_n - 2)
	for offset in range(8):
		var t_lv: int = start_lv + offset
		var st_d: Dictionary = BP_TIER_STYLE[(t_lv - 1) % BP_TIER_STYLE.size()]
		var t_col: Color = st_d["col"]
		var passed: bool = lv_n > t_lv
		var is_cur: bool = (lv_n == t_lv)

		var bg_c: Color = Color(0.14, 0.34, 0.80) if is_cur else ToonStyle.PANEL_DEEP
		var bd_c: Color = GOLD if is_cur else (EMERALD if passed else ToonStyle.PANEL_LIGHT)
		var t_card := PanelContainer.new()
		t_card.custom_minimum_size = Vector2(118, 146)
		t_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		t_card.add_theme_stylebox_override("panel", ToonStyle.with_margins(
			ToonStyle.sbox(bg_c, 18, bd_c, 3 if is_cur else 2, 5 if is_cur else 4, 4), 8.0, 8.0, 8.0, 10.0))
		_bp_nodes_row.add_child(t_card)

		var tvb := VBoxContainer.new()
		tvb.alignment = BoxContainer.ALIGNMENT_CENTER
		tvb.add_theme_constant_override("separation", 6)
		t_card.add_child(tvb)

		var hdr_col: Color = Color(1.0, 0.90, 0.36) if is_cur else (Color(0.95, 0.99, 1.0) if passed else ToonStyle.TEXT_SOFT)
		tvb.add_child(UiTheme.label("TIER %d" % t_lv, 12, hdr_col, 3))

		var b_pill := ToonKit.ToonPill.new(String(st_d["badge"]), GOLD if is_cur else t_col, ToonStyle.INK_BLUE if (is_cur or t_col == GOLD) else Color(1, 1, 1), 16)
		b_pill.custom_minimum_size = Vector2(56, 38)
		b_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tvb.add_child(b_pill)

		tvb.add_child(UiTheme.label(String(st_d["tag"]), 11, Color(1.0, 1.0, 1.0) if (is_cur or passed) else ToonStyle.TEXT_SOFT, 2))

		var pill_txt: String = "AKTIF" if is_cur else ("SELESAI" if passed else "Lv.%d" % t_lv)
		var pill_bg: Color = GOLD if is_cur else (EMERALD if passed else Color(0.16, 0.28, 0.56))
		var pill_fg: Color = ToonStyle.INK_BLUE if is_cur else Color(1.0, 1.0, 1.0)
		var st_pill := ToonKit.ToonPill.new(pill_txt, pill_bg, pill_fg, 11)
		st_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tvb.add_child(st_pill)

func _on_claim_all_pressed() -> void:
	_claiming_all = true
	_claim_next_ready()

func _claim_next_ready() -> void:
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc == null or not rc.has_method("claim_mission"):
		_claiming_all = false
		return
	for m in _last_missions:
		if m is Dictionary:
			var d: Dictionary = m as Dictionary
			var prog: int = int(d.get("progress", 0))
			var tgt: int = maxi(1, int(d.get("target", 1)))
			if int(d.get("claimed", 0)) == 0 and prog >= tgt:
				if _status_lbl != null:
					_status_lbl.text = "Mengklaim %s..." % String(d.get("title", "Misi"))
				rc.claim_mission(String(d.get("mission_id", "")))
				return
	_claiming_all = false

func refresh() -> void:
	_connect_client()
	var rc: Node = get_node_or_null("/root/RankingClient")
	var xp: int = 0
	if rc != null:
		if "daily_missions" in rc and rc.daily_missions is Array:
			_last_missions = rc.daily_missions
		if "local_xp" in rc:
			xp = int(rc.local_xp)
		var is_fresh: bool = rc.has_method("is_data_fresh") and bool(rc.call("is_data_fresh", 45))
		if not is_fresh and rc.has_method("fetch_missions"):
			rc.fetch_missions()
	_refresh_bp_track(xp)
	_render_list()

func refresh_all() -> void:
	refresh()

func _on_missions_loaded(ok: bool, missions: Array, _day_key: String) -> void:
	_last_missions = missions
	var rc: Node = get_node_or_null("/root/RankingClient")
	var xp: int = int(rc.local_xp) if (rc != null and "local_xp" in rc) else 0
	_refresh_bp_track(xp)
	if _status_lbl != null:
		_status_lbl.text = "Misi tersinkron ke server" if ok else "Mode offline · cache misi lokal"
	_render_list()

func _on_mission_claimed(ok: bool, mission_id: String, rxp: int, rrp: int) -> void:
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc != null and "daily_missions" in rc and rc.daily_missions is Array:
		_last_missions = rc.daily_missions
	var xp: int = int(rc.local_xp) if (rc != null and "local_xp" in rc) else 0
	if _status_lbl != null:
		var rp_part: String = (", +%d PTS" % rrp) if rrp > 0 else ""
		_status_lbl.text = ("Hadiah diklaim (+%d XP%s)!" % [rxp, rp_part]) if ok else ("Gagal klaim misi %s" % mission_id)
	_refresh_bp_track(xp)
	_render_list()
	if ok and _claiming_all:
		_claim_next_ready()
	else:
		_claiming_all = false

func _render_list() -> void:
	if _list_box == null:
		return
	for ch in _list_box.get_children():
		ch.queue_free()

	var total_n: int = 0
	var done_n: int = 0
	var ready_n: int = 0
	for m in _last_missions:
		if m is Dictionary:
			total_n += 1
			var d0: Dictionary = m as Dictionary
			var done0: bool = int(d0.get("progress", 0)) >= maxi(1, int(d0.get("target", 1)))
			if done0:
				done_n += 1
				if int(d0.get("claimed", 0)) == 0:
					ready_n += 1

	if _missions_hdr_lbl != null:
		_missions_hdr_lbl.text = "MISI HARIAN AKTIF" if total_n == 0 else ("MISI HARIAN AKTIF (%d/%d)" % [done_n, total_n])
	if _claim_all_btn != null:
		_claim_all_btn.visible = ready_n > 0
		_claim_all_btn.text = "KLAIM SEMUA (%d)" % ready_n

	if _last_missions.is_empty():
		_list_box.add_child(UiTheme.label("Belum ada misi harian untuk hari ini.", 14, ToonStyle.TEXT_SOFT, 3))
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
		var pct: int = clampi(int(round(float(prog) * 100.0 / float(tgt))), 0, 100)
		var vis: Dictionary = _mission_visual(mid, title)
		var vcol: Color = vis["col"]

		var ready_claim: bool = done and not claimed
		var row_bd: Color = EMERALD if ready_claim else (GOLD if done else ToonStyle.PANEL_LIGHT)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 74)
		card.add_theme_stylebox_override("panel", ToonStyle.with_margins(
			ToonStyle.sbox(ToonStyle.PANEL_DEEP, 18, row_bd, 3 if ready_claim else 2, 5 if ready_claim else 4, 4), 14.0, 9.0, 14.0, 11.0))
		_list_box.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(hb)

		var tag_fg: Color = ToonStyle.INK_BLUE if vcol == GOLD else Color(1.0, 1.0, 1.0)
		var tag_pill := ToonKit.ToonPill.new(String(vis["tag"]), vcol, tag_fg, 13)
		tag_pill.custom_minimum_size = Vector2(58, 38)
		hb.add_child(tag_pill)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 6)
		hb.add_child(vb)

		var tl := UiTheme.label(title, 15, Color(1.0, 1.0, 1.0), 4)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		vb.add_child(tl)

		var m_bar := ToonProgressBar.new(12.0, EMERALD if done else ToonStyle.PANEL_LIGHT)
		m_bar.set_progress(float(mini(prog, tgt)), float(tgt))
		vb.add_child(m_bar)

		var st_lbl := UiTheme.label("SELESAI" if done else ("%d / %d" % [prog, tgt]), 14, Color(0.55, 1.0, 0.68) if done else Color(1.0, 0.90, 0.36), 3)
		st_lbl.custom_minimum_size = Vector2(88, 0)
		hb.add_child(st_lbl)

		var rew_cap := PanelContainer.new()
		rew_cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rew_cap.add_theme_stylebox_override("panel", ToonStyle.with_margins(
			ToonStyle.sbox(Color(0.04, 0.14, 0.44), 14, GOLD, 2, 3, 2), 12.0, 5.0, 12.0, 6.0))
		hb.add_child(rew_cap)
		var rtv := VBoxContainer.new()
		rtv.alignment = BoxContainer.ALIGNMENT_CENTER
		rtv.add_theme_constant_override("separation", 0)
		rew_cap.add_child(rtv)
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
			var pr_b: Button = ToonKit.btn("%d%%" % pct, "slate", 14, Vector2(120, 44))
			pr_b.disabled = true
			hb.add_child(pr_b)
		_make_scroll_friendly(card)

	var bot_sp := Control.new()
	bot_sp.custom_minimum_size = Vector2(0, 16)
	bot_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list_box.add_child(bot_sp)
