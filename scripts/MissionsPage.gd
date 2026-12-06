extends VBoxContainer
# MissionsPage.gd — Halaman Battle Pass & Misi bergaya ToonKit Modern AAA (selaras mockup 193440.png):
# - Header: tombol 3D KEMBALI (biru), plakat judul BATTLE PASS & MISI ber-mahkota & bintang PNG, pil Rank + REFRESH emas
# - Track Season Battle Pass: kartu Lv.X bermahkota + 8 kartu Tier 3D berikon PNG glossy (tier aktif menyala emas) + garis node progress
# - Panel Misi Harian Aktif: tab emas aktif + timer reset + daftar baris misi berikon PNG, progress bar, pil hadiah PNG, & tombol 3D GO/KLAIM/DIKLAIM
# - Footer Banner: pita biru-emas dengan bintang PNG

const UiTheme = preload("res://scripts/UiTheme.gd")
const ToonKit = preload("res://scripts/ToonKit.gd")
const ToonStyle = preload("res://scripts/ToonStyle.gd")

const GOLD: Color = ToonStyle.GOLD
const AMBER: Color = Color(1.0, 0.62, 0.10)
const EMERALD: Color = Color(0.16, 0.84, 0.44)

const ICO_COINS: String = "res://assets/ui/toon/icon_bp_coins.png"
const ICO_GEMS: String = "res://assets/ui/toon/icon_bp_gems.png"
const ICO_CROWN: String = "res://assets/ui/toon/icon_bp_crown.png"
const ICO_CHEST: String = "res://assets/ui/toon/icon_bp_chest.png"
const ICO_DICE: String = "res://assets/ui/toon/icon_rule_dice.png"
const ICO_CAPTURE: String = "res://assets/ui/toon/icon_rule_capture.png"
const ICO_SHIELD: String = "res://assets/ui/toon/icon_rule_shield.png"
const ICO_STAR: String = "res://assets/ui/toon/icon_rule_star.png"

signal back_requested

var _rank_pill_lbl: Label = null
var _claim_all_btn: Button = null
var _pass_lv_lbl: Label = null
var _pass_xp_lbl: Label = null
var _bp_bar: ToonProgressBar = null
var _timer_lbl: Label = null
var _bp_scroll: ScrollContainer = null
var _bp_nodes_row: HBoxContainer = null
var _missions_hdr_btn: Button = null
var _missions_reset_lbl: Label = null
var _status_lbl: Label = null
var _event_pill: PanelContainer = null
var _event_pill_lbl: Label = null
var _list_scroll: ScrollContainer = null
var _list_box: VBoxContainer = null
var _countdown_timer: Timer = null
var _last_missions: Array = []
var _claiming_all: bool = false

const BP_TIER_STYLE: Array = [
	{"icon": ICO_COINS,   "val": "2K",  "col": Color(1.00, 0.78, 0.18)},
	{"icon": ICO_GEMS,    "val": "50",  "col": Color(0.18, 0.78, 1.00)},
	{"icon": ICO_SHIELD,  "val": "3x",  "col": Color(0.60, 0.38, 1.00)},
	{"icon": ICO_CROWN,   "val": "3x",  "col": Color(1.00, 0.76, 0.16)},
	{"icon": ICO_CAPTURE, "val": "5x",  "col": Color(0.22, 0.74, 0.98)},
	{"icon": ICO_DICE,    "val": "5x",  "col": Color(0.92, 0.96, 1.00)},
	{"icon": ICO_CHEST,   "val": "1x",  "col": Color(0.68, 0.36, 0.98)},
	{"icon": ICO_STAR,    "val": "10x", "col": Color(1.00, 0.82, 0.20)},
]

class ToonProgressBar extends ProgressBar:
	func _init(bar_h: float = 12.0, fill_col: Color = Color(0.16, 0.84, 0.44)) -> void:
		show_percentage = false
		min_value = 0.0
		max_value = 1.0
		value = 0.0
		custom_minimum_size = Vector2(0, bar_h)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bg_sb := StyleBoxFlat.new()
		bg_sb.bg_color = Color(0.03, 0.12, 0.38)
		bg_sb.set_corner_radius_all(int(bar_h * 0.5))
		bg_sb.border_color = Color(0.24, 0.54, 0.96)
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

func _icon_tex(path: String, sz: int) -> TextureRect:
	var tr := TextureRect.new()
	tr.custom_minimum_size = Vector2(sz, sz)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(path):
		tr.texture = load(path) as Texture2D
	return tr

func _make_icon_pill(icon_path: String, txt: String, bg: Color, border: Color, fg: Color = Color(1, 1, 1), icon_sz: int = 20, fs: int = 13) -> Array:
	var pc := PanelContainer.new()
	pc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pc.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(bg, 18, border, 2, 4, 3), 12.0, 5.0, 14.0, 6.0))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 6)
	pc.add_child(hb)
	hb.add_child(_icon_tex(icon_path, icon_sz))
	var lb := UiTheme.label(txt, fs, fg, 3)
	hb.add_child(lb)
	return [pc, lb]

func _build_ui() -> void:
	var outer := MarginContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_theme_constant_override("margin_left", 16)
	outer.add_theme_constant_override("margin_right", 16)
	outer.add_theme_constant_override("margin_top", 10)
	outer.add_theme_constant_override("margin_bottom", 10)
	add_child(outer)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 8)
	outer.add_child(root_vb)

	# 1. HEADER MODERN (KEMBALI | PLAKAT BATTLE PASS & MISI BERMAHKOTA | RANK PILL + REFRESH)
	var head := HBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 10)
	root_vb.add_child(head)

	var back_btn: Button = ToonKit.btn("KEMBALI", "blue", 15, Vector2(138, 46))
	back_btn.pressed.connect(func(): back_requested.emit())
	head.add_child(back_btn)

	var title_wrap := CenterContainer.new()
	title_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_DEEP, 26, GOLD, 4, 7, 10), 22.0, 5.0, 22.0, 8.0))
	var phb := HBoxContainer.new()
	phb.alignment = BoxContainer.ALIGNMENT_CENTER
	phb.add_theme_constant_override("separation", 10)
	plate.add_child(phb)
	phb.add_child(_icon_tex(ICO_STAR, 24))
	phb.add_child(_icon_tex(ICO_CROWN, 28))
	var ttl_l := UiTheme.label("BATTLE PASS & MISI", 22, Color(1.0, 0.90, 0.34), 7)
	ttl_l.add_theme_color_override("font_outline_color", ToonStyle.INK_BLUE)
	phb.add_child(ttl_l)
	phb.add_child(_icon_tex(ICO_STAR, 24))
	title_wrap.add_child(plate)
	head.add_child(title_wrap)

	var right_hb := HBoxContainer.new()
	right_hb.alignment = BoxContainer.ALIGNMENT_END
	right_hb.add_theme_constant_override("separation", 8)
	head.add_child(right_hb)

	var rp_pair: Array = _make_icon_pill(ICO_GEMS, "Rank: S1-2026", ToonStyle.PANEL_DEEP, ToonStyle.PANEL_LIGHT, Color(1, 1, 1), 20, 12)
	_rank_pill_lbl = rp_pair[1]
	right_hb.add_child(rp_pair[0])

	_claim_all_btn = ToonKit.btn("KLAIM SEMUA", "green", 13, Vector2(140, 44))
	_claim_all_btn.visible = false
	_claim_all_btn.pressed.connect(_on_claim_all_pressed)
	right_hb.add_child(_claim_all_btn)

	var sync_b: Button = ToonKit.btn("REFRESH", "gold", 14, Vector2(118, 46))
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

	# 2. TRACK SEASON BATTLE PASS (BIRU SAPPHIRE EMBOSS BINGKAI EMAS)
	var bp_frame := PanelContainer.new()
	bp_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bp_frame.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_BLUE, 24, GOLD, 4, 7, 10), 10.0, 10.0, 10.0, 12.0))
	root_vb.add_child(bp_frame)

	var bp_hb := HBoxContainer.new()
	bp_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bp_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	bp_hb.add_theme_constant_override("separation", 8)
	bp_frame.add_child(bp_hb)

	var arr_l: Button = ToonKit.btn("<", "gold", 18, Vector2(38, 60))
	arr_l.pressed.connect(func(): _scroll_bp(-250))
	bp_hb.add_child(arr_l)

	# Kartu Level Kiri Bermahkota Emas
	var lv_box := PanelContainer.new()
	lv_box.custom_minimum_size = Vector2(204, 174)
	lv_box.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_DEEP, 20, GOLD, 3, 6, 6), 12.0, 8.0, 12.0, 10.0))
	bp_hb.add_child(lv_box)

	var lv_vb := VBoxContainer.new()
	lv_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	lv_vb.add_theme_constant_override("separation", 4)
	lv_box.add_child(lv_vb)

	var lv_top := HBoxContainer.new()
	lv_top.alignment = BoxContainer.ALIGNMENT_CENTER
	lv_top.add_theme_constant_override("separation", 5)
	lv_vb.add_child(lv_top)
	lv_top.add_child(_icon_tex(ICO_CROWN, 24))
	lv_top.add_child(UiTheme.label("SEASON PASS", 12, Color(1.0, 0.90, 0.36), 3))

	_pass_lv_lbl = UiTheme.label("Lv. 1", 32, Color(1.0, 1.0, 1.0), 6)
	lv_vb.add_child(_pass_lv_lbl)

	_bp_bar = ToonProgressBar.new(11.0, GOLD)
	lv_vb.add_child(_bp_bar)

	_pass_xp_lbl = UiTheme.label("0 / 100 XP", 11, Color(0.92, 0.97, 1.0), 2)
	lv_vb.add_child(_pass_xp_lbl)

	_timer_lbl = UiTheme.label("Sisa Waktu: Aktif", 10, ToonStyle.TEXT_SOFT, 2)
	lv_vb.add_child(_timer_lbl)

	var pass_pill := ToonKit.ToonPill.new("SUPER PASS AKTIF", GOLD, ToonStyle.INK_BLUE, 11)
	pass_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv_vb.add_child(pass_pill)

	# Scrollbar Horizontal 8 Kartu Tier + Node Progress
	_bp_scroll = ScrollContainer.new()
	_bp_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bp_scroll.custom_minimum_size = Vector2(0, 178)
	_bp_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_bp_scroll.scroll_deadzone = 12
	_bp_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	bp_hb.add_child(_bp_scroll)

	_bp_nodes_row = HBoxContainer.new()
	_bp_nodes_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bp_nodes_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bp_nodes_row.add_theme_constant_override("separation", 8)
	_bp_scroll.add_child(_bp_nodes_row)

	var arr_r: Button = ToonKit.btn(">", "gold", 18, Vector2(38, 60))
	arr_r.pressed.connect(func(): _scroll_bp(250))
	bp_hb.add_child(arr_r)

	# 3. PANEL MISI HARIAN AKTIF (BIRU SAPPHIRE EMBOSS BINGKAI EMAS)
	var list_card := PanelContainer.new()
	list_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_card.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_BLUE, 24, GOLD, 4, 7, 10), 14.0, 10.0, 14.0, 12.0))
	root_vb.add_child(list_card)

	var list_vb := VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 8)
	list_card.add_child(list_vb)

	# Baris Header Tab Misi + Status + Timer Refresh
	var m_hdr := HBoxContainer.new()
	m_hdr.add_theme_constant_override("separation", 10)
	m_hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	list_vb.add_child(m_hdr)

	_missions_hdr_btn = ToonKit.btn("MISI HARIAN AKTIF", "gold", 14, Vector2(236, 40))
	ToonKit.style_tab(_missions_hdr_btn, ToonStyle.kind_color("gold"), true, 14)
	m_hdr.add_child(_missions_hdr_btn)

	var ev_pair: Array = _make_icon_pill(ICO_STAR, "EVENT AKTIF", ToonStyle.kind_color("orange"), GOLD, Color(1, 1, 1), 16, 12)
	_event_pill = ev_pair[0]
	_event_pill_lbl = ev_pair[1]
	_event_pill.visible = false
	m_hdr.add_child(_event_pill)

	_status_lbl = UiTheme.label("Selesaikan misi untuk naikkan Level Pass & XP!", 12, Color(0.76, 1.0, 0.84), 2)
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	m_hdr.add_child(_status_lbl)

	var mr_pair: Array = _make_icon_pill(ICO_STAR, "Refresh dalam: --j --m", ToonStyle.PANEL_DEEP, ToonStyle.PANEL_LIGHT, Color(1, 1, 1), 16, 12)
	_missions_reset_lbl = mr_pair[1]
	m_hdr.add_child(mr_pair[0])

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
	_list_box.add_theme_constant_override("separation", 7)
	_list_scroll.add_child(_list_box)

	# 4. FOOTER BANNER BAWAH (PERSIS MOCKUP)
	var foot_wrap := CenterContainer.new()
	foot_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.add_child(foot_wrap)

	var foot_pill := PanelContainer.new()
	foot_pill.add_theme_stylebox_override("panel", ToonStyle.with_margins(
		ToonStyle.sbox(ToonStyle.PANEL_DEEP, 20, ToonStyle.PANEL_LIGHT, 2, 4, 6), 24.0, 5.0, 24.0, 6.0))
	foot_wrap.add_child(foot_pill)

	var fhb := HBoxContainer.new()
	fhb.alignment = BoxContainer.ALIGNMENT_CENTER
	fhb.add_theme_constant_override("separation", 10)
	foot_pill.add_child(fhb)
	fhb.add_child(_icon_tex(ICO_STAR, 20))
	fhb.add_child(UiTheme.label("Main, Selesaikan Misi, Dapatkan Hadiah Menarik!", 14, Color(1.0, 0.94, 0.56), 4))
	fhb.add_child(_icon_tex(ICO_STAR, 20))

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

func _mission_icon_path(mid: String, title: String) -> String:
	var s: String = (mid + " " + title).to_lower()
	if s.contains("win") or s.contains("menang"):
		return ICO_CROWN
	if s.contains("ludo") or s.contains("dadu") or s.contains("main"):
		return ICO_DICE
	if s.contains("elim") or s.contains("kill") or s.contains("tendang") or s.contains("makan"):
		return ICO_CAPTURE
	if s.contains("blok") or s.contains("bertahan"):
		return ICO_SHIELD
	return ICO_STAR

func _reward_icon_path(rxp: int, rrp: int) -> String:
	if rrp > 0:
		return ICO_GEMS
	if rxp >= 150:
		return ICO_CROWN
	if rxp >= 100:
		return ICO_COINS
	return ICO_STAR

func _update_timers() -> void:
	var wib_sec: int = int(Time.get_unix_time_from_system()) + 7 * 3600
	var sec_in_day: int = posmod(wib_sec, 86400)
	var rem_s: int = maxi(0, 86400 - sec_in_day)
	var hrs: int = rem_s / 3600
	var mins: int = (rem_s % 3600) / 60
	if _missions_reset_lbl != null:
		_missions_reset_lbl.text = "Refresh dalam: %d Jam %02d Menit" % [hrs, mins]

	var rc: Node = get_node_or_null("/root/RankingClient")
	if _event_pill != null and _event_pill_lbl != null:
		var ev_s: String = String(rc.call("active_event_summary")) if (rc != null and rc.has_method("active_event_summary")) else ""
		_event_pill.visible = ev_s != ""
		if ev_s != "":
			_event_pill_lbl.text = ev_s
	if _rank_pill_lbl != null:
		var s_id: String = String(rc.active_season) if (rc != null and "active_season" in rc and String(rc.active_season) != "") else "S1-2026"
		_rank_pill_lbl.text = "Rank: %s" % s_id
	if _timer_lbl != null:
		if rc != null and rc.has_method("season_remaining_text"):
			var s_rem: String = String(rc.season_remaining_text())
			_timer_lbl.text = ("Sisa Waktu: %s" % s_rem) if s_rem != "" else "Super Pass Aktif"
		else:
			_timer_lbl.text = "Super Pass Aktif"

func _refresh_bp_track(xp: int) -> void:
	var lp: Dictionary = _level_progress_from_xp(xp)
	var lv_n: int = int(lp["level"])
	var in_lv: int = int(lp["in_lv"])
	var req_lv: int = maxi(1, int(lp["req"]))

	if _pass_lv_lbl != null:
		_pass_lv_lbl.text = "Lv. %d" % lv_n
	if _pass_xp_lbl != null:
		_pass_xp_lbl.text = "%d / %d XP" % [in_lv, req_lv]
	if _bp_bar != null:
		_bp_bar.set_progress(float(in_lv), float(req_lv))
	_update_timers()

	if _bp_nodes_row == null:
		return
	for ch in _bp_nodes_row.get_children():
		ch.queue_free()

	var start_lv: int = maxi(1, lv_n - 1)
	for offset in range(8):
		var t_lv: int = start_lv + offset
		var st_d: Dictionary = BP_TIER_STYLE[(t_lv - 1) % BP_TIER_STYLE.size()]
		var passed: bool = lv_n > t_lv
		var is_cur: bool = (lv_n == t_lv)

		var col_wrap := VBoxContainer.new()
		col_wrap.custom_minimum_size = Vector2(114, 174)
		col_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
		col_wrap.add_theme_constant_override("separation", 5)
		_bp_nodes_row.add_child(col_wrap)

		# Kartu Tier: Tier aktif kuning-emas menyala (persis mockup!), lainnya biru cobalt glossy
		var bg_c: Color = Color(1.00, 0.84, 0.28) if is_cur else (Color(0.12, 0.36, 0.82) if passed else ToonStyle.PANEL_DEEP)
		var bd_c: Color = Color(1.00, 0.96, 0.68) if is_cur else (EMERALD if passed else ToonStyle.PANEL_LIGHT)
		var t_card := PanelContainer.new()
		t_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		t_card.add_theme_stylebox_override("panel", ToonStyle.with_margins(
			ToonStyle.sbox(bg_c, 18, bd_c, 3 if is_cur else 2, 5 if is_cur else 4, 5), 6.0, 6.0, 6.0, 8.0))
		col_wrap.add_child(t_card)

		var tvb := VBoxContainer.new()
		tvb.alignment = BoxContainer.ALIGNMENT_CENTER
		tvb.add_theme_constant_override("separation", 4)
		t_card.add_child(tvb)

		var hdr_col: Color = ToonStyle.INK_BLUE if is_cur else Color(0.92, 0.97, 1.0)
		var hdr_ol: int = 0 if is_cur else 3
		tvb.add_child(UiTheme.label("TIER %d" % t_lv, 11, hdr_col, hdr_ol))

		tvb.add_child(_icon_tex(String(st_d["icon"]), 54))

		var val_col: Color = ToonStyle.INK_BLUE if is_cur else Color(1.0, 1.0, 1.0)
		tvb.add_child(UiTheme.label(String(st_d["val"]), 15, val_col, 0 if is_cur else 4))

		var pill_txt: String = "AKTIF" if is_cur else ("SELESAI" if passed else "Lv.%d" % t_lv)
		var pill_bg: Color = Color(1.0, 0.96, 0.66) if is_cur else (EMERALD if passed else Color(0.08, 0.22, 0.56))
		var pill_fg: Color = ToonStyle.INK_BLUE if is_cur else Color(1.0, 1.0, 1.0)
		var st_pill := ToonKit.ToonPill.new(pill_txt, pill_bg, pill_fg, 10)
		st_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tvb.add_child(st_pill)

		# Node progress bulat di bawah kartu tier
		var dot := PanelContainer.new()
		dot.custom_minimum_size = Vector2(18, 18)
		dot.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var dot_bg: Color = GOLD if (is_cur or passed) else ToonStyle.PANEL_DEEP
		var dot_bd: Color = Color(1, 1, 1) if is_cur else (GOLD if passed else ToonStyle.PANEL_LIGHT)
		dot.add_theme_stylebox_override("panel", ToonStyle.sbox(dot_bg, 9, dot_bd, 2, 2, 2))
		col_wrap.add_child(dot)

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
	if ok:
		ToonKit.spawn_reward_burst(self, size * 0.5, ICO_COINS if rrp <= 0 else ICO_GEMS, 9)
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

	if _missions_hdr_btn != null:
		_missions_hdr_btn.text = "MISI HARIAN AKTIF" if total_n == 0 else ("MISI HARIAN AKTIF (%d/%d)" % [done_n, total_n])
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
		var ready_claim: bool = done and not claimed

		var row_bd: Color = GOLD if ready_claim else (EMERALD if done else Color(0.24, 0.56, 0.96, 0.70))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(0, 58)
		card.add_theme_stylebox_override("panel", ToonStyle.with_margins(
			ToonStyle.sbox(ToonStyle.PANEL_DEEP, 16, row_bd, 3 if ready_claim else 2, 4 if ready_claim else 3, 3), 12.0, 6.0, 12.0, 7.0))
		_list_box.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(hb)

		# Kiri: Ikon PNG 3D glossy
		hb.add_child(_icon_tex(_mission_icon_path(mid, title), 34))

		# Judul Misi
		var tl := UiTheme.label(title, 15, Color(1.0, 1.0, 1.0), 3)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(tl)

		# Progres angka + bar ramping membulat
		var prog_lbl := UiTheme.label("%d / %d" % [mini(prog, tgt), tgt], 13, Color(0.90, 0.96, 1.0), 3)
		prog_lbl.custom_minimum_size = Vector2(46, 0)
		hb.add_child(prog_lbl)

		var m_bar := ToonProgressBar.new(11.0, EMERALD if done else ToonStyle.PANEL_LIGHT)
		m_bar.custom_minimum_size = Vector2(180, 11)
		m_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		m_bar.set_progress(float(mini(prog, tgt)), float(tgt))
		hb.add_child(m_bar)

		# Pil hadiah gelap dengan ikon PNG 3D
		var rew_txt: String = "+%d XP" % rxp if rrp <= 0 else "+%d XP +%d PTS" % [rxp, rrp]
		var rew_pair: Array = _make_icon_pill(_reward_icon_path(rxp, rrp), rew_txt, Color(0.03, 0.12, 0.36), GOLD, Color(1.0, 0.92, 0.42), 22, 13)
		rew_pair[0].custom_minimum_size = Vector2(126, 36)
		hb.add_child(rew_pair[0])

		# Kanan: Tombol 3D KLAIM (emas) / DIKLAIM (hijau) / GO > (biru langit)
		if claimed:
			hb.add_child(ToonKit.done_btn("DIKLAIM", 14, Vector2(112, 40)))
		elif done:
			var mid_cap: String = mid
			var claim_b: Button = ToonKit.btn("KLAIM", "gold", 14, Vector2(112, 40))
			claim_b.pressed.connect(func():
				var rc: Node = get_node_or_null("/root/RankingClient")
				if rc != null and rc.has_method("claim_mission"):
					rc.claim_mission(mid_cap)
			)
			hb.add_child(claim_b)
		else:
			var go_b: Button = ToonKit.btn("GO >", "blue", 14, Vector2(112, 40))
			go_b.pressed.connect(func(): back_requested.emit())
			hb.add_child(go_b)
		_make_scroll_friendly(card)

	var bot_sp := Control.new()
	bot_sp.custom_minimum_size = Vector2(0, 10)
	bot_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list_box.add_child(bot_sp)
