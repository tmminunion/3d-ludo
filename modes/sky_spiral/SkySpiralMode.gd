extends Node3D
# SkySpiralMode.gd — Controller playable 3D untuk mode modular "Sky Spiral" (Papan 3 Lantai).
# Sepenuhnya terpisah dari modes/ludo/LudoMode.gd; berbagi PawnCatalog & PlayerProfile.

signal exit_requested
signal restart_requested

const PlayerProfile = preload("res://scripts/PlayerProfile.gd")
const PawnCatalog = preload("res://scripts/PawnCatalog.gd")
const SkySpiralTrackScript = preload("res://modes/sky_spiral/SkySpiralTrack.gd")
const SkySpiralBoardBuilderScript = preload("res://modes/sky_spiral/SkySpiralBoardBuilder.gd")

const DEFAULT_MAP_PATH: String = "res://modes/sky_spiral/maps/sky_spiral_temple.json"
const TEAM_NAMES: Array = ["BIRU", "MERAH", "KUNING", "HIJAU"]
const TEAM_COLORS: Array = [
	Color(0.16, 0.52, 0.96),
	Color(0.92, 0.24, 0.28),
	Color(0.96, 0.78, 0.16),
	Color(0.20, 0.76, 0.36),
]

var _track = SkySpiralTrackScript.new()
var _arena_refs: Dictionary = {}
var _crown_node: Node3D = null
var _sfx: Node = null

var _cam_pivot: Node3D = null
var _cam: Camera3D = null
var _cam_yaw: float = 0.68
var _cam_pitch: float = -0.62
var _cam_dist: float = 17.5
var _cam_target_y: float = 1.6
var _dragging: bool = false
var _drag_moved: bool = false

# State permainan: 4 tim x 4 pion
var _player_team: int = 0
var _turn_team: int = 0
var _dice_val: int = 0
var _six_streak: int = 0
var _phase: String = "ROLL" # ROLL | SELECT | ANIM | GAME_OVER
var _pawns: Array = []      # Array[Dictionary]: {team, idx, progress, node, base_scale}
var _valid_moves: Array = []
var _finished_counts: Array = [0, 0, 0, 0]

# HUD nodes
var _hud: CanvasLayer = null
var _turn_lbl: Label = null
var _tier_lbl: Label = null
var _toast_lbl: Label = null
var _toast_timer: float = 0.0
var _roll_btn: Button = null
var _dice_lbl: Label = null
var _pawn_bar: HBoxContainer = null
var _score_lbls: Array = []
var _end_panel: PanelContainer = null
var _end_title: Label = null

func can_rematch_in_room() -> bool:
	return false

func start_mode(cfg: Dictionary) -> void:
	_sfx = cfg.get("sfx_owner", get_node_or_null("/root/Sfx"))
	_player_team = clampi(int(cfg.get("player_color", 0)), 0, 3)
	var opts: Dictionary = cfg.get("options", {}) as Dictionary
	var map_path: String = String(opts.get("map_path", DEFAULT_MAP_PATH))
	if not _track.load_from_json(map_path):
		_track.setup({})

	_arena_refs = SkySpiralBoardBuilderScript.build_arena(self, _track)
	_crown_node = _arena_refs.get("crown_node", null) as Node3D

	_setup_camera()
	_spawn_all_pawns()
	_build_hud()

	_turn_team = _player_team
	_phase = "ROLL"
	_six_streak = 0
	_update_hud()
	_show_toast("SKY SPIRAL 3 LANTAI! Capai Puncak Mahkota!", 2.8)
	if _turn_team != _player_team:
		_schedule_ai_turn()

func _setup_camera() -> void:
	_cam_pivot = Node3D.new()
	_cam_pivot.position = Vector3(0.0, _cam_target_y, 0.0)
	add_child(_cam_pivot)

	_cam = Camera3D.new()
	_cam.fov = 44.0
	_cam.near = 0.2
	_cam.far = 160.0
	_cam_pivot.add_child(_cam)
	_cam.current = true
	_apply_camera_transform()

func _apply_camera_transform() -> void:
	if _cam_pivot == null or _cam == null:
		return
	var cp: float = cos(_cam_pitch)
	var sp: float = sin(_cam_pitch)
	var offset := Vector3(
		sin(_cam_yaw) * cp * _cam_dist,
		-sp * _cam_dist,
		cos(_cam_yaw) * cp * _cam_dist
	)
	_cam.position = offset
	_cam.look_at(_cam_pivot.global_position, Vector3.UP)

func _spawn_all_pawns() -> void:
	_pawns.clear()
	_finished_counts = [0, 0, 0, 0]
	var player_pawn_id: String = PlayerProfile.get_selected_pawn()
	var team_pawn_ids: Array = ["", "", "", ""]
	team_pawn_ids[_player_team] = player_pawn_id
	for ti in range(4):
		if ti != _player_team:
			team_pawn_ids[ti] = PawnCatalog.pick_ai_pawn_id(ti * 17 + 5, player_pawn_id)

	for ti in range(4):
		var tcol: Color = TEAM_COLORS[ti] as Color
		var pid: String = String(team_pawn_ids[ti])
		for pi in range(4):
			var inst: Dictionary = PawnCatalog.instantiate_pawn(pid, tcol)
			var pnode: Node3D = inst.get("node", null) as Node3D
			if pnode == null:
				pnode = Node3D.new()
			pnode.scale *= 0.82
			var home_pos: Vector3 = _track.get_home_slot_pos(ti, pi)
			pnode.position = home_pos
			add_child(pnode)
			_pawns.append({
				"team": ti,
				"idx": pi,
				"progress": -1,
				"node": pnode,
				"base_scale": pnode.scale,
			})

func _process(delta: float) -> void:
	if _crown_node != null:
		_crown_node.rotate_y(delta * 0.9)
	if _cam_pivot != null:
		_cam_pivot.position.y = lerpf(_cam_pivot.position.y, _cam_target_y, clampf(delta * 4.0, 0.0, 1.0))
		_apply_camera_transform()
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_lbl != null:
			_toast_lbl.visible = false

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging = true
				_drag_moved = false
			else:
				var was_click: bool = _dragging and not _drag_moved
				_dragging = false
				if was_click and _phase == "SELECT" and _turn_team == _player_team:
					_try_pick_pawn_at(mb.position)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cam_dist = clampf(_cam_dist - 1.2, 10.5, 24.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cam_dist = clampf(_cam_dist + 1.2, 10.5, 24.0)
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		if mm.relative.length() > 2.0:
			_drag_moved = true
		_cam_yaw -= mm.relative.x * 0.007
		_cam_pitch = clampf(_cam_pitch - mm.relative.y * 0.005, -1.18, -0.28)
	elif event is InputEventScreenDrag:
		var sd := event as InputEventScreenDrag
		_drag_moved = true
		_cam_yaw -= sd.relative.x * 0.007
		_cam_pitch = clampf(_cam_pitch - sd.relative.y * 0.005, -1.18, -0.28)

func _try_pick_pawn_at(screen_pos: Vector2) -> void:
	if _cam == null:
		return
	var best_idx: int = -1
	var best_dist: float = 72.0
	for p_i in _valid_moves:
		var pd: Dictionary = _pawns[int(p_i)] as Dictionary
		var pnode: Node3D = pd["node"] as Node3D
		if pnode == null:
			continue
		var wp: Vector3 = pnode.global_position + Vector3(0.0, 0.55, 0.0)
		if _cam.is_position_behind(wp):
			continue
		var sp: Vector2 = _cam.unproject_position(wp)
		var d: float = sp.distance_to(screen_pos)
		if d < best_dist:
			best_dist = d
			best_idx = int(p_i)
	if best_idx >= 0:
		_execute_move(best_idx)

func _on_roll_pressed() -> void:
	if _phase != "ROLL" or _turn_team != _player_team:
		return
	_perform_roll()

func _perform_roll() -> void:
	_phase = "ANIM"
	_play_sfx("ludo_dice_roll")
	_dice_val = randi_range(1, 6)
	if _dice_lbl != null:
		_dice_lbl.text = str(_dice_val)
	if _dice_val == 6:
		_six_streak += 1
	else:
		_six_streak = 0

	if _six_streak >= 3:
		_six_streak = 0
		_show_toast("TIM %s: 3x ENAM! Giliran hangus." % String(TEAM_NAMES[_turn_team]), 1.6)
		await get_tree().create_timer(0.85).timeout
		_advance_turn(false)
		return

	_valid_moves = _get_valid_pawns_for(_turn_team, _dice_val)
	if _valid_moves.is_empty():
		_show_toast("TIM %s dapat %d — tidak ada pion bisa jalan." % [String(TEAM_NAMES[_turn_team]), _dice_val], 1.4)
		await get_tree().create_timer(0.75).timeout
		_advance_turn(false)
		return

	if _turn_team == _player_team:
		if _valid_moves.size() == 1:
			_execute_move(int(_valid_moves[0]))
		else:
			_phase = "SELECT"
			_update_hud()
			_show_toast("Pilih pion untuk melangkah %d petak!" % _dice_val, 2.0)
	else:
		await get_tree().create_timer(0.42).timeout
		var chosen: int = _choose_ai_pawn(_valid_moves, _dice_val)
		_execute_move(chosen)

func _get_valid_pawns_for(team_idx: int, dice: int) -> Array:
	var out: Array = []
	for i in range(_pawns.size()):
		var pd: Dictionary = _pawns[i] as Dictionary
		if int(pd["team"]) == team_idx and _track.can_move(int(pd["progress"]), dice):
			out.append(i)
	return out

func _choose_ai_pawn(candidates: Array, dice: int) -> int:
	var best_i: int = int(candidates[0])
	var best_score: float = -9999.0
	for ci in candidates:
		var idx: int = int(ci)
		var pd: Dictionary = _pawns[idx] as Dictionary
		var prog: int = int(pd["progress"])
		var next_prog: int = 0 if prog < 0 else prog + dice
		var gtile: int = _track.progress_to_global_tile(int(pd["team"]), next_prog)
		var sc: float = float(next_prog) * 2.0
		if next_prog == SkySpiralTrackScript.FINISH_PROGRESS:
			sc += 200.0
		if prog < 0:
			sc += 45.0
		var ev: Dictionary = _track.get_special_event(gtile)
		if String(ev.get("type", "")) == "trampoline":
			sc += 120.0
		elif String(ev.get("type", "")) == "slide":
			sc -= 95.0
		if not _track.is_safe_tile(gtile) and _has_opponent_at(int(pd["team"]), gtile):
			sc += 85.0
		if sc > best_score:
			best_score = sc
			best_i = idx
	return best_i

func _has_opponent_at(team_idx: int, global_tile: int) -> bool:
	for pd_v in _pawns:
		var pd: Dictionary = pd_v as Dictionary
		var pt: int = int(pd["team"])
		var pr: int = int(pd["progress"])
		if pt != team_idx and pr >= 0 and pr < SkySpiralTrackScript.FINISH_PROGRESS:
			if _track.progress_to_global_tile(pt, pr) == global_tile:
				return true
	return false

func _execute_move(pawn_global_idx: int) -> void:
	_phase = "ANIM"
	_valid_moves.clear()
	_update_hud()

	var pd: Dictionary = _pawns[pawn_global_idx] as Dictionary
	var ti: int = int(pd["team"])
	var pnode: Node3D = pd["node"] as Node3D
	var from_prog: int = int(pd["progress"])
	var step_tiles: Array = _track.compute_step_global_path(ti, from_prog, _dice_val)
	var new_prog: int = 0 if from_prog < 0 else (from_prog + _dice_val)

	for gt_v in step_tiles:
		var gt: int = int(gt_v)
		var dest: Vector3 = _tile_standing_pos(gt, pawn_global_idx)
		_cam_target_y = lerpf(1.4, 4.4, clampf(dest.y / 5.2, 0.0, 1.0))
		await _hop_node(pnode, dest, 0.16, 0.55)
		_play_sfx("ludo_step")

	pd["progress"] = new_prog
	var land_tile: int = _track.progress_to_global_tile(ti, new_prog)
	var grant_bonus: bool = (_dice_val == 6)

	# Cek kejadian spesial: Trampolin naik lantai atau Perosotan turun lantai!
	if new_prog < SkySpiralTrackScript.FINISH_PROGRESS:
		var ev: Dictionary = _track.get_special_event(land_tile)
		var etype: String = String(ev.get("type", ""))
		if etype == "trampoline":
			var to_tile: int = int(ev.get("to_tile", land_tile))
			var to_prog: int = _track.global_tile_to_progress(ti, to_tile)
			_show_toast("TRAMPOLIN! %s melompat ke Lantai %d!" % [String(TEAM_NAMES[ti]), _track.get_tile_tier(to_tile)], 2.0)
			_play_sfx("ludo_dice_bounce")
			var dest_up: Vector3 = _tile_standing_pos(to_tile, pawn_global_idx)
			_cam_target_y = lerpf(1.4, 4.4, clampf(dest_up.y / 5.2, 0.0, 1.0))
			await _hop_node(pnode, dest_up, 0.48, 2.2)
			pd["progress"] = to_prog
			land_tile = to_tile
		elif etype == "slide":
			var to_tile2: int = int(ev.get("to_tile", land_tile))
			var to_prog2: int = _track.global_tile_to_progress(ti, to_tile2)
			_show_toast("PEROSOTAN! %s meluncur ke Lantai %d!" % [String(TEAM_NAMES[ti]), _track.get_tile_tier(to_tile2)], 2.0)
			var dest_dn: Vector3 = _tile_standing_pos(to_tile2, pawn_global_idx)
			_cam_target_y = lerpf(1.4, 4.4, clampf(dest_dn.y / 5.2, 0.0, 1.0))
			await _slide_node(pnode, dest_dn, 0.55)
			pd["progress"] = to_prog2
			land_tile = to_tile2

	# Cek capture lawan jika bukan petak aman
	if int(pd["progress"]) < SkySpiralTrackScript.FINISH_PROGRESS and not _track.is_safe_tile(land_tile):
		for oi in range(_pawns.size()):
			var opd: Dictionary = _pawns[oi] as Dictionary
			if int(opd["team"]) != ti and int(opd["progress"]) >= 0 and int(opd["progress"]) < SkySpiralTrackScript.FINISH_PROGRESS:
				if _track.progress_to_global_tile(int(opd["team"]), int(opd["progress"])) == land_tile:
					opd["progress"] = -1
					var op_node: Node3D = opd["node"] as Node3D
					var back_pos: Vector3 = _track.get_home_slot_pos(int(opd["team"]), int(opd["idx"]))
					_play_sfx("ludo_kill")
					_show_toast("TIM %s menyingkirkan pion %s!" % [String(TEAM_NAMES[ti]), String(TEAM_NAMES[int(opd["team"])])], 1.8)
					await _hop_node(op_node, back_pos, 0.35, 1.6)
					grant_bonus = true

	# Cek finish di Puncak Mahkota
	if int(pd["progress"]) >= SkySpiralTrackScript.FINISH_PROGRESS:
		_finished_counts[ti] = int(_finished_counts[ti]) + 1
		grant_bonus = true
		_play_sfx("victory")
		_show_toast("TIM %s mencapai PUNCAK MAHKOTA! (%d/4)" % [String(TEAM_NAMES[ti]), int(_finished_counts[ti])], 2.2)
		if int(_finished_counts[ti]) >= 4:
			_finish_game(ti)
			return

	_advance_turn(grant_bonus)

func _tile_standing_pos(global_tile: int, pawn_global_idx: int) -> Vector3:
	var base: Vector3 = _track.get_tile_pos(global_tile) + Vector3(0.0, 0.14, 0.0)
	if global_tile == SkySpiralTrackScript.FINISH_PROGRESS:
		var ang: float = float(pawn_global_idx % 4) * (TAU / 4.0)
		return base + Vector3(cos(ang) * 0.42, 0.0, sin(ang) * 0.42)
	return base

func _hop_node(node: Node3D, target: Vector3, dur: float, arc_h: float) -> void:
	if node == null or not is_instance_valid(node):
		return
	var start: Vector3 = node.position
	var elapsed: float = 0.0
	while elapsed < dur:
		if not is_inside_tree():
			return
		var dt: float = get_process_delta_time()
		elapsed = minf(dur, elapsed + dt)
		var t: float = elapsed / maxf(0.001, dur)
		var p: Vector3 = start.lerp(target, t)
		p.y += sin(t * PI) * arc_h
		node.position = p
		await get_tree().process_frame
	node.position = target

func _slide_node(node: Node3D, target: Vector3, dur: float) -> void:
	if node == null or not is_instance_valid(node):
		return
	var start: Vector3 = node.position
	var mid: Vector3 = start.lerp(target, 0.5)
	var out_dir: Vector3 = Vector3(mid.x, 0.0, mid.z).normalized()
	if out_dir.length_squared() < 0.01:
		out_dir = Vector3(1.0, 0.0, 0.0)
	var ctrl: Vector3 = mid + out_dir * 2.1 + Vector3(0.0, 0.55, 0.0)
	var elapsed: float = 0.0
	while elapsed < dur:
		if not is_inside_tree():
			return
		var dt: float = get_process_delta_time()
		elapsed = minf(dur, elapsed + dt)
		var t: float = elapsed / maxf(0.001, dur)
		var u: float = 1.0 - t
		node.position = u * u * start + 2.0 * u * t * ctrl + t * t * target
		await get_tree().process_frame
	node.position = target

func _advance_turn(extra_turn: bool) -> void:
	if _phase == "GAME_OVER":
		return
	if not extra_turn:
		_turn_team = (_turn_team + 1) % 4
		_six_streak = 0
	_phase = "ROLL"
	_update_hud()
	if _turn_team != _player_team:
		_schedule_ai_turn()

func _schedule_ai_turn() -> void:
	await get_tree().create_timer(0.55).timeout
	if is_inside_tree() and _phase == "ROLL" and _turn_team != _player_team:
		_perform_roll()

func _finish_game(winner_team: int) -> void:
	_phase = "GAME_OVER"
	_update_hud()
	if _end_panel != null and _end_title != null:
		if winner_team == _player_team:
			_end_title.text = "MENANG! JUARA SKY SPIRAL!"
			_play_sfx("victory")
		else:
			_end_title.text = "TIM %s MENJUARAI SKY SPIRAL" % String(TEAM_NAMES[winner_team])
			_play_sfx("defeat")
		_end_panel.visible = true

func _play_sfx(key: String) -> void:
	if _sfx != null and _sfx.has_method("play"):
		_sfx.call("play", key)

func _build_hud() -> void:
	_hud = CanvasLayer.new()
	add_child(_hud)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(root)

	# Bar atas: Kembali, Status Giliran, Reset Kamera
	var top := HBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 14
	top.offset_top = 12
	top.offset_right = -14
	top.offset_bottom = 64
	top.add_theme_constant_override("separation", 10)
	root.add_child(top)

	var back_btn := _make_btn("KELUAR", Color(0.84, 0.24, 0.28))
	back_btn.custom_minimum_size = Vector2(104, 46)
	back_btn.pressed.connect(func(): exit_requested.emit())
	top.add_child(back_btn)

	var info_panel := PanelContainer.new()
	info_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ip_sb := StyleBoxFlat.new()
	ip_sb.bg_color = Color(0.08, 0.14, 0.28, 0.86)
	ip_sb.set_corner_radius_all(14)
	ip_sb.set_border_width_all(2)
	ip_sb.border_color = Color(0.95, 0.78, 0.28, 0.85)
	info_panel.add_theme_stylebox_override("panel", ip_sb)
	top.add_child(info_panel)

	var ip_vb := VBoxContainer.new()
	ip_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	info_panel.add_child(ip_vb)

	_turn_lbl = Label.new()
	_turn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_turn_lbl.add_theme_font_size_override("font_size", 18)
	ip_vb.add_child(_turn_lbl)

	_tier_lbl = Label.new()
	_tier_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tier_lbl.add_theme_font_size_override("font_size", 12)
	_tier_lbl.add_theme_color_override("font_color", Color(0.85, 0.93, 1.0))
	ip_vb.add_child(_tier_lbl)

	var cam_btn := _make_btn("KAMERA", Color(0.18, 0.46, 0.86))
	cam_btn.custom_minimum_size = Vector2(104, 46)
	cam_btn.pressed.connect(func():
		_cam_yaw = 0.68
		_cam_pitch = -0.62
		_cam_dist = 17.5
		_cam_target_y = 1.6
	)
	top.add_child(cam_btn)

	# Skor puncak 4 tim di kiri
	var sc_box := VBoxContainer.new()
	sc_box.position = Vector2(14, 78)
	sc_box.add_theme_constant_override("separation", 4)
	root.add_child(sc_box)
	_score_lbls.clear()
	for ti in range(4):
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 14)
		l.add_theme_color_override("font_color", TEAM_COLORS[ti] as Color)
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.14, 0.95))
		l.add_theme_constant_override("outline_size", 4)
		sc_box.add_child(l)
		_score_lbls.append(l)

	# Toast event di tengah atas
	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_toast_lbl.offset_top = 74
	_toast_lbl.offset_bottom = 112
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.add_theme_font_size_override("font_size", 18)
	_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.95, 0.55))
	_toast_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.16, 0.95))
	_toast_lbl.add_theme_constant_override("outline_size", 5)
	_toast_lbl.visible = false
	root.add_child(_toast_lbl)

	# Bar bawah: Pilih Pion + Tombol Lempar Dadu
	var bot := VBoxContainer.new()
	bot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bot.offset_left = 16
	bot.offset_right = -16
	bot.offset_top = -132
	bot.offset_bottom = -14
	bot.alignment = BoxContainer.ALIGNMENT_END
	bot.add_theme_constant_override("separation", 8)
	root.add_child(bot)

	_pawn_bar = HBoxContainer.new()
	_pawn_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_pawn_bar.add_theme_constant_override("separation", 8)
	bot.add_child(_pawn_bar)

	var roll_row := HBoxContainer.new()
	roll_row.alignment = BoxContainer.ALIGNMENT_CENTER
	roll_row.add_theme_constant_override("separation", 12)
	bot.add_child(roll_row)

	_dice_lbl = Label.new()
	_dice_lbl.text = "-"
	_dice_lbl.custom_minimum_size = Vector2(56, 54)
	_dice_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dice_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_dice_lbl.add_theme_font_size_override("font_size", 28)
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.98, 0.96, 0.90)
	dsb.set_corner_radius_all(12)
	dsb.set_border_width_all(3)
	dsb.border_color = Color(0.94, 0.72, 0.22)
	_dice_lbl.add_theme_stylebox_override("normal", dsb)
	_dice_lbl.add_theme_color_override("font_color", Color(0.12, 0.16, 0.28))
	roll_row.add_child(_dice_lbl)

	_roll_btn = _make_btn("LEMPAR DADU", Color(0.95, 0.68, 0.14))
	_roll_btn.custom_minimum_size = Vector2(210, 54)
	_roll_btn.pressed.connect(_on_roll_pressed)
	roll_row.add_child(_roll_btn)

	# Modal Game Over
	_end_panel = PanelContainer.new()
	_end_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_end_panel.custom_minimum_size = Vector2(360, 210)
	_end_panel.visible = false
	var ep_sb := StyleBoxFlat.new()
	ep_sb.bg_color = Color(0.08, 0.14, 0.30, 0.96)
	ep_sb.set_corner_radius_all(18)
	ep_sb.set_border_width_all(3)
	ep_sb.border_color = Color(0.96, 0.78, 0.24)
	_end_panel.add_theme_stylebox_override("panel", ep_sb)
	root.add_child(_end_panel)

	var ep_vb := VBoxContainer.new()
	ep_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	ep_vb.add_theme_constant_override("separation", 14)
	_end_panel.add_child(ep_vb)

	_end_title = Label.new()
	_end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title.add_theme_font_size_override("font_size", 22)
	ep_vb.add_child(_end_title)

	var ep_btns := HBoxContainer.new()
	ep_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	ep_btns.add_theme_constant_override("separation", 12)
	ep_vb.add_child(ep_btns)

	var again_btn := _make_btn("MAIN LAGI", Color(0.18, 0.72, 0.38))
	again_btn.custom_minimum_size = Vector2(140, 46)
	again_btn.pressed.connect(func(): restart_requested.emit())
	ep_btns.add_child(again_btn)

	var lobby_btn := _make_btn("LOBI", Color(0.20, 0.48, 0.88))
	lobby_btn.custom_minimum_size = Vector2(120, 46)
	lobby_btn.pressed.connect(func(): exit_requested.emit())
	ep_btns.add_child(lobby_btn)

func _make_btn(txt: String, col: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color.WHITE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(2)
	sb.border_color = col.lightened(0.35)
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = col.lightened(0.12)
	b.add_theme_stylebox_override("hover", sbh)
	return b

func _update_hud() -> void:
	if _turn_lbl != null:
		var who: String = "GILIRAN KAMU" if _turn_team == _player_team else "GILIRAN AI"
		_turn_lbl.text = "%s — TIM %s" % [who, String(TEAM_NAMES[_turn_team])]
		_turn_lbl.add_theme_color_override("font_color", (TEAM_COLORS[_turn_team] as Color).lightened(0.25))
	if _tier_lbl != null:
		_tier_lbl.text = "SKY SPIRAL • Geser layar untuk putar kamera 3D"
	for ti in range(4):
		if ti < _score_lbls.size():
			var tag: String = " (KAMU)" if ti == _player_team else ""
			(_score_lbls[ti] as Label).text = "%s%s: %d/4" % [String(TEAM_NAMES[ti]), tag, int(_finished_counts[ti])]
	if _roll_btn != null:
		_roll_btn.disabled = not (_phase == "ROLL" and _turn_team == _player_team)
	if _pawn_bar != null:
		for ch in _pawn_bar.get_children():
			ch.queue_free()
		if _phase == "SELECT" and _turn_team == _player_team:
			for pi_v in _valid_moves:
				var p_idx: int = int(pi_v)
				var pd: Dictionary = _pawns[p_idx] as Dictionary
				var pr: int = int(pd["progress"])
				var lbl: String = "PION %d (MARKAS)" % [int(pd["idx"]) + 1] if pr < 0 else "PION %d (LT.%d)" % [int(pd["idx"]) + 1, _track.get_tile_tier(_track.progress_to_global_tile(int(pd["team"]), pr))]
				var pb := _make_btn(lbl, TEAM_COLORS[_player_team] as Color)
				pb.custom_minimum_size = Vector2(132, 40)
				pb.pressed.connect(func(): _execute_move(p_idx))
				_pawn_bar.add_child(pb)

func _show_toast(msg: String, dur: float = 2.0) -> void:
	if _toast_lbl == null:
		return
	_toast_lbl.text = msg
	_toast_lbl.visible = true
	_toast_timer = dur
