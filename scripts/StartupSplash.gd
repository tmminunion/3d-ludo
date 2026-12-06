extends Control
# StartupSplash.gd — Layar loading startup ber-branding 3D Ludo.
# Memuat seluruh data awal secara paralel saat startup (DLC, Profil, Leaderboard/Rank, Misi/Battle Pass, Shop/VP, & AI Matchmaking)
# sehingga ketika pemain masuk lobi dan membuka Rank / Misi / Shop, seluruh data sudah tersedia seketika.

signal finished

const PlayerProfile = preload("res://scripts/PlayerProfile.gd")

const MIN_SHOW_SEC: float = 1.4
const MAX_WAIT_SEC: float = 6.0

var _t: float = 0.0
var _progress: float = 0.0
var _target_progress: float = 0.20
var _dlc_done: bool = false
var _profile_done: bool = false
var _ranking_done: bool = false
var _exiting: bool = false

var _logo: TextureRect = null
var _logo_base_y: float = 0.0
var _bar_fill: ColorRect = null
var _bar_track: Panel = null
var _status_lbl: Label = null
var _pct_lbl: Label = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 100
	_build_ui()
	_hook_startup_signals()

func _build_ui() -> void:
	# Latar gelap cyberpunk menyatu mulus dengan boot_splash/bg_color (#0A0F24)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0392157, 0.0588235, 0.1411765, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 18)
	vbox.custom_minimum_size = Vector2(460, 0)
	center.add_child(vbox)

	# Wadah logo agar animasi mengambang tidak menggeser layout
	var logo_holder := Control.new()
	logo_holder.custom_minimum_size = Vector2(360, 320)
	logo_holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(logo_holder)

	_logo = TextureRect.new()
	_logo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo.texture = _load_brand_logo()
	_logo.pivot_offset = Vector2(180, 160)
	_logo.scale = Vector2(0.86, 0.86)
	_logo.modulate = Color(1, 1, 1, 0)
	logo_holder.add_child(_logo)
	_logo_base_y = _logo.position.y

	var tw := create_tween().set_parallel(true)
	tw.tween_property(_logo, "scale", Vector2(1.0, 1.0), 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_logo, "modulate:a", 1.0, 0.35)

	# Progress bar neon cyan -> emas
	_bar_track = Panel.new()
	_bar_track.custom_minimum_size = Vector2(420, 14)
	_bar_track.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var track_sb := StyleBoxFlat.new()
	track_sb.bg_color = Color(0.08, 0.14, 0.28, 0.92)
	track_sb.border_color = Color(0.18, 0.84, 1.0, 0.55)
	track_sb.set_border_width_all(2)
	track_sb.set_corner_radius_all(8)
	_bar_track.add_theme_stylebox_override("panel", track_sb)
	vbox.add_child(_bar_track)

	_bar_fill = ColorRect.new()
	_bar_fill.color = Color(0.18, 0.88, 1.0, 1.0)
	_bar_fill.position = Vector2(3, 3)
	_bar_fill.size = Vector2(0, 8)
	_bar_track.add_child(_bar_fill)

	# Baris status + persentase
	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(420, 24)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(row)

	_status_lbl = Label.new()
	_status_lbl.text = "Memuat aset & arena 3D..."
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.add_theme_font_size_override("font_size", 15)
	_status_lbl.add_theme_color_override("font_color", Color(0.72, 0.88, 1.0, 0.95))
	row.add_child(_status_lbl)

	_pct_lbl = Label.new()
	_pct_lbl.text = "0%"
	_pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pct_lbl.add_theme_font_size_override("font_size", 15)
	_pct_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.22, 1.0))
	row.add_child(_pct_lbl)

	# Footer versi di bagian bawah layar
	var ver_str: String = String(ProjectSettings.get_setting("application/config/version", "1.0.0"))
	var foot := Label.new()
	foot.text = "3D LUDO  v%s  ·  nufat.id" % ver_str
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	foot.offset_top = -38.0
	foot.offset_bottom = -12.0
	foot.add_theme_font_size_override("font_size", 13)
	foot.add_theme_color_override("font_color", Color(0.48, 0.64, 0.84, 0.72))
	add_child(foot)

func _load_brand_logo() -> Texture2D:
	for p in ["res://assets/logo_startup.png", "res://assets/boot_splash.png", "res://assets/icon_512.png"]:
		if ResourceLoader.exists(p):
			var r: Resource = ResourceLoader.load(p)
			if r is Texture2D:
				return r as Texture2D
	return null

func _hook_startup_signals() -> void:
	# 1. Sinkronisasi DLC & papan 3D
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and dlc.has_signal("manifest_loaded"):
		dlc.connect("manifest_loaded", Callable(self, "_on_dlc_ready"), CONNECT_ONE_SHOT)
		if dlc.has_method("begin_startup_sync"):
			dlc.call("begin_startup_sync")
	else:
		_dlc_done = true

	# 2. Sinkronisasi Profil, Leaderboard/Rank, Misi/Battle Pass, Shop/VP & Matchmaking AI
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc != null:
		if PlayerProfile.needs_server_bootstrap() and rc.has_signal("profile_bootstrapped"):
			rc.connect("profile_bootstrapped", Callable(self, "_on_profile_ready"), CONNECT_ONE_SHOT)
		else:
			_profile_done = true
		if rc.has_method("begin_startup_sync"):
			rc.call("begin_startup_sync")
		else:
			_ranking_done = true
	else:
		_profile_done = true
		_ranking_done = true

func _on_dlc_ready(_pkgs: Array) -> void:
	_dlc_done = true

func _on_profile_ready(_ok: bool, _player: Dictionary) -> void:
	_profile_done = true

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

	if _logo != null:
		_logo.position.y = _logo_base_y + sin(_t * 2.5) * 5.0

	if _exiting:
		return

	var rc: Node = get_node_or_null("/root/RankingClient")
	var rank_ratio: float = 1.0
	if rc != null and rc.has_method("is_startup_sync_done"):
		_ranking_done = bool(rc.call("is_startup_sync_done"))
		if rc.has_method("get_startup_sync_counts"):
			var cnt: Vector2i = rc.call("get_startup_sync_counts")
			rank_ratio = clampf(float(cnt.x) / float(maxi(1, cnt.y)), 0.0, 1.0)
	else:
		_ranking_done = true

	# Progres gabungan: 15% boot + 25% DLC + 10% profil + 50% ranking/misi/shop
	var base_target: float = clampf(_t / MAX_WAIT_SEC, 0.0, 0.88)
	var real_progress: float = 0.15 + (0.25 if _dlc_done else 0.0) + (0.10 if _profile_done else 0.0) + (0.50 * rank_ratio)
	_target_progress = clampf(maxf(base_target, real_progress), 0.0, 1.0)

	var all_synced: bool = _dlc_done and _profile_done and _ranking_done
	var ready_to_finish: bool = (_t >= MIN_SHOW_SEC and all_synced) or (_t >= MAX_WAIT_SEC)
	if ready_to_finish:
		_target_progress = 1.0

	_progress = move_toward(_progress, _target_progress, delta * (2.0 if ready_to_finish else 0.85))
	_update_bar_ui(rc, all_synced)

	if ready_to_finish and _progress >= 0.995:
		_finish_splash()

func _update_bar_ui(rc: Node, all_synced: bool) -> void:
	var max_w: float = maxf(0.0, _bar_track.size.x - 6.0)
	_bar_fill.size.x = max_w * _progress
	# Warna bergeser halus dari cyan ke emas saat mendekati 100%
	_bar_fill.color = Color(0.18, 0.88, 1.0).lerp(Color(1.0, 0.82, 0.20), _progress * 0.65)
	var pct: int = clampi(int(round(_progress * 100.0)), 0, 100)
	_pct_lbl.text = "%d%%" % pct
	if pct >= 100 and all_synced:
		_status_lbl.text = "Semua data siap · Membuka lobi..."
	elif not _dlc_done:
		_status_lbl.text = "Memuat papan DLC & aset 3D..."
	elif rc != null and rc.has_method("get_startup_sync_status_text"):
		_status_lbl.text = String(rc.call("get_startup_sync_status_text"))
	elif pct < 100:
		_status_lbl.text = "Menyiapkan lobi 3D Ludo..."
	else:
		_status_lbl.text = "Siap bermain!"

func _finish_splash() -> void:
	if _exiting:
		return
	_exiting = true
	if _status_lbl != null:
		_status_lbl.text = "Membuka lobi 3D Ludo..."
	# Tetap solid (opacity 1.0) saat emit finished agar Main.gd sempat membangun Lobi di belakangnya tanpa layar gelap
	finished.emit()

func fade_out_and_free() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(queue_free)

func _draw() -> void:
	var cx: float = size.x * 0.5
	var cy: float = size.y * 0.43
	var pulse: float = 1.0 + sin(_t * 2.2) * 0.035
	draw_arc(Vector2(cx, cy), 195.0 * pulse, 0.0, TAU, 48, Color(0.18, 0.86, 1.0, 0.14), 2.0, true)
	draw_arc(Vector2(cx, cy), 152.0 / pulse, 0.0, TAU, 48, Color(1.0, 0.80, 0.20, 0.11), 1.6, true)
