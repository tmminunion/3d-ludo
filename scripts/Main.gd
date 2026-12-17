extends Node3D
# Main.gd — Root controller standalone 3D Ludo.
# Alur: StartupSplash (branding + sync) -> LoginGate (sekali saja bila belum ada sesi) -> LudoMainLobby (kartu semua map + Profil/Rank/Battle Pass) -> LudoLobby (sub-menu pilih pion) -> LudoMode (3D).

const StartupSplashScript = preload("res://scripts/StartupSplash.gd")
const Loc = preload("res://scripts/Loc.gd")
const LoginGateScript = preload("res://scripts/LoginGate.gd")
const LudoMainLobbyScript = preload("res://scripts/LudoMainLobby.gd")
const LudoLobbyScript = preload("res://modes/ludo/LudoLobby.gd")
const LudoModeScript = preload("res://modes/ludo/LudoMode.gd")
const PlayerProfile = preload("res://scripts/PlayerProfile.gd")
const LudoCatalog = preload("res://modes/ludo/LudoCatalog.gd")
const ProfilePageScript = preload("res://scripts/ProfilePage.gd")
const RankingPanelScript = preload("res://scripts/RankingPanel.gd")
const MissionsPageScript = preload("res://scripts/MissionsPage.gd")
const SeasonProgressPageScript = preload("res://scripts/SeasonProgressPage.gd")
const WorkshopPageScript = preload("res://scripts/WorkshopPage.gd")
const PawnGalleryPageScript = preload("res://scripts/PawnGalleryPage.gd")

var _ui_layer: CanvasLayer = null
var _startup_splash: Control = null
var _main_lobby: Control = null
var _sub_lobby: Control = null
var _active_mode: Node = null

var _lobby_state: Dictionary = {
	"ludo_board": LudoCatalog.DEFAULT_BOARD_ID,
	"ludo_dice": LudoCatalog.DEFAULT_DICE_ID,
	"ludo_flag": LudoCatalog.DEFAULT_FLAG_ID,
	"ludo_players": 4,
	"pc": 0,
}
var _last_match_opts: Dictionary = {}
var _is_launching: bool = false
var _loading_overlay: Control = null

func _ready() -> void:
	Loc.ensure_init()
	_ui_layer = CanvasLayer.new()
	_ui_layer.layer = 10
	add_child(_ui_layer)

	var ga: Node = get_node_or_null("/root/GoogleAuth")
	if ga != null and ga.has_signal("signed_out"):
		ga.connect("signed_out", Callable(self, "_on_signed_out"))

	_show_startup_splash()

func _show_startup_splash() -> void:
	_stop_mode()
	_clear_ui()
	var splash: Control = StartupSplashScript.new()
	_startup_splash = splash
	_ui_layer.add_child(splash)
	splash.connect("finished", Callable(self, "_on_startup_finished"), CONNECT_ONE_SHOT)

func _on_startup_finished() -> void:
	var rc: Node = get_node_or_null("/root/RankingClient")
	var require_login_gate: bool = false
	if rc != null and rc.has_method("should_show_login_gate"):
		require_login_gate = bool(rc.call("should_show_login_gate"))
	var ga: Node = get_node_or_null("/root/GoogleAuth")
	var has_sess: bool = (ga != null and ga.has_method("has_session") and bool(ga.call("has_session")))
	# Tahan splash di atas (z_index=100) sambil membangun Lobi / LoginGate di belakangnya agar tidak ada jeda layar gelap
	var splash_ref: Control = _startup_splash
	_startup_splash = null
	if require_login_gate and not has_sess:
		_show_login_gate(splash_ref)
	else:
		if not has_sess and ga != null and ga.has_method("continue_as_guest"):
			ga.call("continue_as_guest")
		_show_main_lobby(splash_ref)
	if splash_ref != null and is_instance_valid(splash_ref):
		call_deferred("_release_splash_after_paint", splash_ref)

func _release_splash_after_paint(splash_ref: Control) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if splash_ref != null and is_instance_valid(splash_ref):
		if splash_ref.has_method("fade_out_and_free"):
			splash_ref.call("fade_out_and_free")
		else:
			splash_ref.queue_free()

func _set_bgm(in_match: bool) -> void:
	var sfx: Node = get_node_or_null("/root/Sfx")
	if sfx == null:
		return
	if in_match:
		sfx.call("set_ludo_bgm_active", true)
	else:
		sfx.call("set_ludo_bgm_active", false)
		sfx.call("set_lobby_bgm_active", true)

func _translate_ui() -> void:
	if _ui_layer != null:
		Loc.translate_tree(_ui_layer)

func _clear_ui(keep_node: Node = null) -> void:
	for ch in _ui_layer.get_children():
		if keep_node != null and ch == keep_node:
			continue
		ch.queue_free()
	_main_lobby = null
	_sub_lobby = null

func _stop_mode() -> void:
	if _active_mode != null and is_instance_valid(_active_mode):
		_active_mode.queue_free()
	_active_mode = null

func _show_login_gate(keep_splash: Node = null) -> void:
	_stop_mode()
	_clear_ui(keep_splash)
	var gate: Control = LoginGateScript.new()
	gate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_layer.add_child(gate)
	gate.connect("login_completed", Callable(self, "_show_main_lobby"))
	call_deferred("_translate_ui")

func _on_signed_out() -> void:
	var rc: Node = get_node_or_null("/root/RankingClient")
	var require_login_gate: bool = (rc != null and rc.has_method("should_show_login_gate") and bool(rc.call("should_show_login_gate")))
	if require_login_gate:
		_show_login_gate()
	else:
		var ga: Node = get_node_or_null("/root/GoogleAuth")
		if ga != null and ga.has_method("continue_as_guest"):
			ga.call("continue_as_guest")
		_show_main_lobby()

func _show_main_lobby(keep_splash: Node = null) -> void:
	_stop_mode()
	_set_bgm(false)
	_clear_ui(keep_splash)
	_main_lobby = LudoMainLobbyScript.new()
	_ui_layer.add_child(_main_lobby)
	_main_lobby.call("set_selected_board", String(_lobby_state.get("ludo_board", LudoCatalog.DEFAULT_BOARD_ID)))
	_main_lobby.connect("map_selected", Callable(self, "_on_map_selected"))
	_main_lobby.connect("profile_requested", Callable(self, "_show_profile_page"))
	_main_lobby.connect("rank_requested", Callable(self, "_show_rank_page"))
	_main_lobby.connect("battle_pass_requested", Callable(self, "_show_battle_pass_page"))
	if _main_lobby.has_signal("shop_requested"):
		_main_lobby.connect("shop_requested", Callable(self, "_show_shop_page"))
	if _main_lobby.has_signal("season_requested"):
		_main_lobby.connect("season_requested", Callable(self, "_show_season_page"))
	if _main_lobby.has_signal("pawn_gallery_requested"):
		_main_lobby.connect("pawn_gallery_requested", Callable(self, "_show_pawn_gallery_page"))

func _mount_themed_page(pg: Control, bg_path: String, tint_top: Color, tint_bot: Color) -> void:
	var wrap := Control.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_layer.add_child(wrap)

	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(bg_path):
		bg.texture = load(bg_path) as Texture2D
	elif ResourceLoader.exists("res://assets/submenu_bg.jpg"):
		bg.texture = load("res://assets/submenu_bg.jpg") as Texture2D
	wrap.add_child(bg)

	var grad := Gradient.new()
	grad.colors = PackedColorArray([tint_top, tint_bot])
	grad.offsets = PackedFloat32Array([0.0, 1.0])
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill_from = Vector2(0.5, 0.0)
	gtex.fill_to = Vector2(0.5, 1.0)
	var scrim := TextureRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.texture = gtex
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(scrim)

	pg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wrap.add_child(pg)

func _show_profile_page() -> void:
	_stop_mode()
	_clear_ui()
	var pg: Control = ProfilePageScript.new()
	_mount_themed_page(pg, "res://assets/ludo/bg_sky_island.jpg", Color(0.22, 0.58, 0.98, 0.22), Color(0.10, 0.28, 0.68, 0.36))
	pg.connect("back_requested", Callable(self, "_show_main_lobby"))
	pg.connect("color_selected", Callable(self, "_on_profile_color"))
	if pg.has_method("refresh"):
		pg.call("refresh", int(_lobby_state.get("pc", 0)))
	call_deferred("_translate_ui")

func _on_profile_color(color_idx: int) -> void:
	_lobby_state["pc"] = color_idx

func _show_rank_page() -> void:
	_stop_mode()
	_clear_ui()
	var rp: Control = RankingPanelScript.new()
	_mount_themed_page(rp, "res://assets/ludo/bg_sky_island.jpg", Color(0.22, 0.58, 0.98, 0.22), Color(0.10, 0.28, 0.68, 0.36))
	rp.connect("back_requested", Callable(self, "_show_main_lobby"))
	_add_play_games_buttons(rp)
	call_deferred("_translate_ui")

# Tombol Layanan game Play (hanya muncul bila plugin tersedia di build Android)
func _add_play_games_buttons(page: Control) -> void:
	var pg: Node = get_node_or_null("/root/PlayGamesClient")
	if pg == null or not bool(pg.call("available")):
		return
	var layer := CanvasLayer.new()
	layer.layer = 5
	page.add_child(layer)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.offset_right = -16
	row.offset_bottom = -12
	layer.add_child(row)
	for item in [["🏅 Achievement", "show_achievements"], ["🏆 Leaderboard", "show_leaderboards"]]:
		var b := Button.new()
		b.text = String(item[0])
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(200, 58)
		b.pressed.connect(Callable(pg, String(item[1])))
		row.add_child(b)

func _show_battle_pass_page() -> void:
	_stop_mode()
	_clear_ui()
	var mp: Control = MissionsPageScript.new()
	_mount_themed_page(mp, "res://assets/ludo/bg_sky_island.jpg", Color(0.22, 0.58, 0.98, 0.22), Color(0.10, 0.28, 0.68, 0.36))
	mp.connect("back_requested", Callable(self, "_show_main_lobby"))
	if mp.has_signal("open_season_requested"):
		mp.connect("open_season_requested", Callable(self, "_show_season_page"))
	call_deferred("_translate_ui")

func _show_season_page() -> void:
	_stop_mode()
	_clear_ui()
	var sp: Control = SeasonProgressPageScript.new()
	_mount_themed_page(sp, "res://assets/ludo/bg_sky_island.jpg", Color(0.22, 0.58, 0.98, 0.22), Color(0.10, 0.28, 0.68, 0.36))
	sp.connect("back_requested", Callable(self, "_show_main_lobby"))
	call_deferred("_translate_ui")

func _show_shop_page() -> void:
	_stop_mode()
	_clear_ui()
	var wp: Control = WorkshopPageScript.new()
	wp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_layer.add_child(wp)
	wp.connect("back_requested", Callable(self, "_show_main_lobby"))
	if wp.has_signal("pawn_gallery_requested"):
		wp.connect("pawn_gallery_requested", Callable(self, "_show_pawn_gallery_page"))
	call_deferred("_translate_ui")

func _show_pawn_gallery_page() -> void:
	_stop_mode()
	_clear_ui()
	var pg: Control = PawnGalleryPageScript.new()
	pg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_layer.add_child(pg)
	pg.connect("back_requested", Callable(self, "_show_shop_page"))
	call_deferred("_translate_ui")

func _on_map_selected(board_id: String) -> void:
	_lobby_state["ludo_board"] = board_id
	_lobby_state["ludo_dice"] = PlayerProfile.dice_id()
	_show_sub_lobby(board_id)

func _show_sub_lobby(board_id: String) -> void:
	_stop_mode()
	_clear_ui()

	var wrap := Control.new()
	wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_layer.add_child(wrap)

	# Latar cerah estetik (gradien langit biru-cyan-lavender + gambar map bercahaya tanpa penutup hitam pekat)
	var sky_grad := Gradient.new()
	sky_grad.colors = PackedColorArray([
		Color(0.24, 0.66, 0.98, 1.0),
		Color(0.36, 0.78, 1.00, 1.0),
		Color(0.42, 0.56, 0.96, 1.0),
	])
	sky_grad.offsets = PackedFloat32Array([0.0, 0.52, 1.0])
	var sky_gt := GradientTexture2D.new()
	sky_gt.gradient = sky_grad
	sky_gt.fill = GradientTexture2D.FILL_LINEAR
	sky_gt.fill_from = Vector2(0.0, 0.0)
	sky_gt.fill_to = Vector2(0.25, 1.0)
	var sky_tr := TextureRect.new()
	sky_tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sky_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky_tr.stretch_mode = TextureRect.STRETCH_SCALE
	sky_tr.texture = sky_gt
	sky_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(sky_tr)

	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.modulate = Color(1.0, 1.0, 1.0, 1.0)
	var toon_bg_path: String = "res://assets/ui/toon/bg.jpg"
	var bg_path: String = "res://assets/ludo/bg_%s.jpg" % board_id
	if ResourceLoader.exists(toon_bg_path):
		bg.texture = load(toon_bg_path) as Texture2D
	elif ResourceLoader.exists(bg_path):
		bg.texture = load(bg_path) as Texture2D
	else:
		var dlc_thumb: Texture2D = LudoCatalog.get_thumb_texture(board_id)
		if dlc_thumb != null:
			bg.texture = dlc_thumb
		elif ResourceLoader.exists("res://assets/ludo/bg_sky_island.jpg"):
			bg.texture = load("res://assets/ludo/bg_sky_island.jpg") as Texture2D
	wrap.add_child(bg)

	var wash_grad := Gradient.new()
	wash_grad.colors = PackedColorArray([
		Color(0.40, 0.82, 1.00, 0.16),
		Color(0.30, 0.58, 0.96, 0.10),
		Color(0.20, 0.38, 0.84, 0.16),
	])
	wash_grad.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	var wash_gt := GradientTexture2D.new()
	wash_gt.gradient = wash_grad
	wash_gt.fill = GradientTexture2D.FILL_LINEAR
	wash_gt.fill_from = Vector2(0.0, 0.0)
	wash_gt.fill_to = Vector2(0.0, 1.0)
	var wash := TextureRect.new()
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	wash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	wash.stretch_mode = TextureRect.STRETCH_SCALE
	wash.texture = wash_gt
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(wash)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	wrap.add_child(margin)

	_sub_lobby = LudoLobbyScript.new()
	margin.add_child(_sub_lobby)
	_sub_lobby.call("sync_state", _lobby_state)
	_sub_lobby.connect("back_requested", Callable(self, "_show_main_lobby"))
	_sub_lobby.connect("state_changed", Callable(self, "_on_sub_state_changed"))
	_sub_lobby.connect("start_mode_requested", Callable(self, "_on_start_ludo"))
	if _sub_lobby.has_signal("change_map_requested"):
		_sub_lobby.connect("change_map_requested", Callable(self, "_show_main_lobby"))
	if _sub_lobby.has_signal("rank_requested"):
		_sub_lobby.connect("rank_requested", Callable(self, "_show_rank_page"))
	call_deferred("_translate_ui")

func _on_sub_state_changed(st: Dictionary) -> void:
	for k in st.keys():
		_lobby_state[k] = st[k]

func _on_start_ludo(_mode_id: String, options: Dictionary) -> void:
	if _is_launching:
		return
	_last_match_opts = options.duplicate(true)
	_launch_match(_last_match_opts)

func _show_match_loading_overlay(board_id: String) -> Control:
	if _loading_overlay != null and is_instance_valid(_loading_overlay):
		_loading_overlay.queue_free()
	var ov := Control.new()
	ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ov.z_index = 120
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	_ui_layer.add_child(ov)
	_loading_overlay = ov

	# Latar belakang artwork map + scrim gelap neon
	var bg_col := ColorRect.new()
	bg_col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_col.color = Color(0.03, 0.06, 0.14, 1.0)
	bg_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(bg_col)

	var bg_tr := TextureRect.new()
	bg_tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tr.modulate = Color(1.0, 1.0, 1.0, 0.34)
	bg_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_path: String = "res://assets/ludo/bg_%s.jpg" % board_id
	if ResourceLoader.exists(bg_path):
		bg_tr.texture = load(bg_path) as Texture2D
	else:
		var dlc_thumb: Texture2D = LudoCatalog.get_thumb_texture(board_id)
		if dlc_thumb != null:
			bg_tr.texture = dlc_thumb
	ov.add_child(bg_tr)

	var scrim := ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.02, 0.05, 0.13, 0.62)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(scrim)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ov.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(440, 0)
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.05, 0.11, 0.24, 0.94)
	csb.border_color = Color(0.24, 0.78, 1.0, 0.85)
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(20)
	csb.content_margin_left = 28
	csb.content_margin_right = 28
	csb.content_margin_top = 24
	csb.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", csb)
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var map_name: String = LudoCatalog.get_board_title(board_id).to_upper()
	if map_name == "":
		map_name = board_id.replace("_", " ").to_upper()

	var tag_lbl := Label.new()
	tag_lbl.text = "MEMASUKI ARENA 3D"
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.add_theme_font_size_override("font_size", 13)
	tag_lbl.add_theme_color_override("font_color", Color(0.32, 0.88, 1.0))
	vb.add_child(tag_lbl)

	var title_lbl := Label.new()
	title_lbl.text = map_name
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 26)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.24))
	vb.add_child(title_lbl)

	var bar_track := Panel.new()
	bar_track.custom_minimum_size = Vector2(380, 14)
	bar_track.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.06, 0.12, 0.24, 0.95)
	bsb.border_color = Color(0.24, 0.78, 1.0, 0.55)
	bsb.set_border_width_all(2)
	bsb.set_corner_radius_all(7)
	bar_track.add_theme_stylebox_override("panel", bsb)
	vb.add_child(bar_track)

	var bar_fill := ColorRect.new()
	bar_fill.color = Color(0.18, 0.88, 1.0, 1.0)
	bar_fill.position = Vector2(3, 3)
	bar_fill.size = Vector2(0, 8)
	bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_track.add_child(bar_fill)
	ov.set_meta("bar_track", bar_track)
	ov.set_meta("bar_fill", bar_fill)
	ov.set_meta("progress", 0.0)

	var status_row := HBoxContainer.new()
	status_row.custom_minimum_size = Vector2(380, 20)
	status_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(status_row)

	var sub_lbl := Label.new()
	sub_lbl.text = "Menyiapkan arena 3D..."
	sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_lbl.add_theme_font_size_override("font_size", 13)
	sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 1.0))
	status_row.add_child(sub_lbl)
	ov.set_meta("sub_lbl", sub_lbl)

	var pct_lbl := Label.new()
	pct_lbl.text = "0%"
	pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pct_lbl.add_theme_font_size_override("font_size", 13)
	pct_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.24))
	status_row.add_child(pct_lbl)
	ov.set_meta("pct_lbl", pct_lbl)

	# Fade-in halus agar transisi dari sub lobby ke loading screen terasa mulus
	ov.modulate = Color(1.0, 1.0, 1.0, 0.0)
	var fade_in: Tween = ov.create_tween()
	fade_in.tween_property(ov, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	return ov

func _apply_match_loading_ratio(ov: Control, ratio: float) -> void:
	if ov == null or not is_instance_valid(ov):
		return
	var r: float = clampf(ratio, 0.0, 1.0)
	ov.set_meta("progress", r)
	var track: Panel = ov.get_meta("bar_track", null) as Panel
	var fill: ColorRect = ov.get_meta("bar_fill", null) as ColorRect
	var pct_lbl: Label = ov.get_meta("pct_lbl", null) as Label
	if fill != null and is_instance_valid(fill):
		var track_w: float = track.size.x if (track != null and is_instance_valid(track) and track.size.x > 10.0) else 380.0
		var max_w: float = maxf(0.0, track_w - 6.0)
		fill.size.x = max_w * r
		fill.color = Color(0.18, 0.88, 1.0).lerp(Color(1.0, 0.82, 0.20), r * 0.65)
	if pct_lbl != null and is_instance_valid(pct_lbl):
		pct_lbl.text = "%d%%" % clampi(int(round(r * 100.0)), 0, 100)

func _tween_match_loading_to(ov: Control, target_ratio: float, status_text: String = "", dur: float = 0.16) -> Tween:
	if ov == null or not is_instance_valid(ov):
		return null
	if status_text != "" and ov.has_meta("sub_lbl"):
		var sl: Label = ov.get_meta("sub_lbl") as Label
		if sl != null and is_instance_valid(sl):
			sl.text = status_text
	if ov.has_meta("progress_tween"):
		var old_tw: Tween = ov.get_meta("progress_tween") as Tween
		if old_tw != null and old_tw.is_running():
			old_tw.kill()
	var from_r: float = float(ov.get_meta("progress", 0.0))
	var to_r: float = clampf(maxf(from_r, target_ratio), 0.0, 1.0)
	var tw: Tween = ov.create_tween()
	tw.tween_method(func(val: float): _apply_match_loading_ratio(ov, val), from_r, to_r, maxf(0.04, dur)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	ov.set_meta("progress_tween", tw)
	return tw

func _on_match_load_progress(ratio: float, status_text: String, ov: Control) -> void:
	_tween_match_loading_to(ov, ratio, status_text, 0.14)

func _launch_match(opts: Dictionary) -> void:
	if _is_launching:
		return
	_is_launching = true
	var map_bid: String = String(opts.get("board_id", _lobby_state.get("ludo_board", LudoCatalog.DEFAULT_BOARD_ID)))
	var ov: Control = _show_match_loading_overlay(map_bid)
	# Tunggu 1 frame agar layout bar_track siap di GPU dengan posisi awal tepat 0%
	await get_tree().process_frame
	if not is_inside_tree():
		_is_launching = false
		return

	# Mulai bar berjalan halus dari 0% -> 14% sebelum membersihkan lobi
	var tw_init: Tween = _tween_match_loading_to(ov, 0.14, "Membersihkan lobi & memuat arena...", 0.14)
	if tw_init != null and tw_init.is_running():
		await tw_init.finished
	if not is_inside_tree():
		_is_launching = false
		return

	_clear_ui(ov)
	_stop_mode()

	var mode_node: Node = LudoModeScript.new()
	add_child(mode_node)
	_active_mode = mode_node
	mode_node.connect("exit_requested", Callable(self, "_on_match_exit"))
	mode_node.connect("restart_requested", Callable(self, "_on_match_restart"))
	if mode_node.has_signal("load_progress"):
		mode_node.connect("load_progress", Callable(self, "_on_match_load_progress").bind(ov))
	var cfg: Dictionary = {
		"options": opts,
		"difficulty": String(_lobby_state.get("diff", "normal")),
		"player_color": int(_lobby_state.get("pc", 0)),
		"sfx_owner": get_node_or_null("/root/Sfx"),
	}
	if mode_node.has_method("start_mode_async"):
		await mode_node.call("start_mode_async", cfg)
	else:
		mode_node.call("start_mode", cfg)
	if not is_inside_tree():
		_is_launching = false
		return

	# Mulai BGM gameplay tepat setelah arena 3D selesai dibangun agar sinkron dengan tampilan
	var sfx_m: Node = get_node_or_null("/root/Sfx")
	if sfx_m != null and sfx_m.has_method("set_ludo_map_bgm"):
		sfx_m.call("set_ludo_map_bgm", map_bid)
	else:
		_set_bgm(true)

	var tw_done: Tween = _tween_match_loading_to(ov, 1.0, "Siap bermain!", 0.18)
	if tw_done != null and tw_done.is_running():
		await tw_done.finished
	if not is_inside_tree():
		_is_launching = false
		return

	await get_tree().process_frame
	await get_tree().process_frame
	_is_launching = false
	if ov != null and is_instance_valid(ov):
		var tw: Tween = create_tween()
		tw.tween_property(ov, "modulate:a", 0.0, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.finished.connect(func():
			if is_instance_valid(ov):
				ov.queue_free()
			if _loading_overlay == ov:
				_loading_overlay = null
		)

func _on_match_exit() -> void:
	_leave_mabar_room()
	_show_main_lobby()

func _on_match_restart() -> void:
	if not _last_match_opts.has("mabar"):
		_launch_match(_last_match_opts)
		return
	# Mabar: rematch dimulai Host dari room agar semua pemain sinkron dan dapat ID match baru
	if _active_mode == null or not bool(_active_mode.call("can_rematch_in_room")):
		_leave_mabar_room()
	_show_sub_lobby(String(_last_match_opts.get("board_id", _lobby_state.get("ludo_board", LudoCatalog.DEFAULT_BOARD_ID))))

# Keluar room agar pemain lain tahu kita pergi (kalau tidak, giliran mereka menggantung)
func _leave_mabar_room() -> void:
	var mn: Node = get_node_or_null("/root/MabarNet")
	if mn != null and _last_match_opts.has("mabar"):
		mn.call("disconnect_room")
