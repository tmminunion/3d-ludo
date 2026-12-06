class_name SkySpiralTrack
extends RefCounted
# SkySpiralTrack.gd — Logika murni jalur 3 lantai Sky Spiral (terpisah penuh dari visual & Ludo Classic).
# - Ring 1 (Lantai 1): global tile 0..23  (24 petak, Y=0.0)
# - Ring 2 (Lantai 2): global tile 24..39 (16 petak, Y=1.85)
# - Ring 3 (Lantai 3): global tile 40..47 (8 petak, Y=3.65)
# - Summit (Mahkota):  global tile 48     (Puncak Finish, Y=5.15)
# Progress pion per tim: -1 = di Markas, 0..47 = berjalan menanjak 3 lantai, 48 = FINISH di Puncak Mahkota.

const RING1_COUNT: int = 24
const RING2_COUNT: int = 16
const RING3_COUNT: int = 8
const TOTAL_TRACK_TILES: int = 48
const FINISH_PROGRESS: int = 48

# Gerbang masuk Lantai 1 untuk 4 tim (Biru, Merah, Kuning, Hijau)
const TEAM_START_OFFSETS: Array = [0, 6, 12, 18]
# Gerbang masuk Lantai 2 & Lantai 3 (proporsional terhadap sudut tim)
const TEAM_RING2_OFFSETS: Array = [0, 4, 8, 12]
const TEAM_RING3_OFFSETS: Array = [0, 2, 4, 6]

var map_data: Dictionary = {}
var tile_positions: Array = []    # Array[Vector3] panjang 49 (0..48)
var tile_tiers: Array = []        # Array[int] panjang 49 (1, 2, 3, 4=summit)
var safe_tiles: Dictionary = {}   # global_tile -> true
var trampolines: Dictionary = {}  # from_global_tile -> {to_tile, label}
var slides: Dictionary = {}       # from_global_tile -> {to_tile, label}
var home_slots: Array = []        # 4 tim x 4 Vector3 slot markas di sudut Lantai 1

func load_from_json(json_path: String) -> bool:
	var f := FileAccess.open(json_path, FileAccess.READ)
	if f == null:
		push_error("SkySpiralTrack: gagal membuka map JSON: " + json_path)
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		push_error("SkySpiralTrack: format JSON tidak valid: " + json_path)
		return false
	setup(parsed as Dictionary)
	return true

func setup(data: Dictionary) -> void:
	map_data = data.duplicate(true)
	tile_positions.clear()
	tile_tiers.clear()
	safe_tiles.clear()
	trampolines.clear()
	slides.clear()
	home_slots.clear()

	var tiers: Array = map_data.get("tiers", []) as Array
	var t1: Dictionary = tiers[0] if tiers.size() > 0 else {"y": 0.0, "half_span": 4.2}
	var t2: Dictionary = tiers[1] if tiers.size() > 1 else {"y": 1.85, "half_span": 2.8}
	var t3: Dictionary = tiers[2] if tiers.size() > 2 else {"y": 3.65, "half_span": 1.45}
	var summit: Dictionary = map_data.get("summit", {"y": 5.15}) as Dictionary

	_append_square_ring(RING1_COUNT, float(t1.get("half_span", 4.2)), float(t1.get("y", 0.0)), 1)
	_append_square_ring(RING2_COUNT, float(t2.get("half_span", 2.8)), float(t2.get("y", 1.85)), 2)
	_append_square_ring(RING3_COUNT, float(t3.get("half_span", 1.45)), float(t3.get("y", 3.65)), 3)
	tile_positions.append(Vector3(0.0, float(summit.get("y", 5.15)), 0.0))
	tile_tiers.append(4)

	for st in (map_data.get("safe_tiles", []) as Array):
		safe_tiles[int(st)] = true
	for tr in (map_data.get("trampolines", []) as Array):
		if tr is Dictionary:
			var d := tr as Dictionary
			trampolines[int(d.get("from_tile", -1))] = {
				"to_tile": int(d.get("to_tile", -1)),
				"label": String(d.get("label", "Trampolin")),
			}
	for sl in (map_data.get("slides", []) as Array):
		if sl is Dictionary:
			var d2 := sl as Dictionary
			slides[int(d2.get("from_tile", -1))] = {
				"to_tile": int(d2.get("to_tile", -1)),
				"label": String(d2.get("label", "Perosotan")),
			}

	# 4 markas kastil di luar 4 sudut Lantai 1
	var hs: float = float(t1.get("half_span", 4.2)) + 1.55
	var hy: float = float(t1.get("y", 0.0)) + 0.12
	var corners: Array = [
		Vector3(-hs, hy, hs),   # 0: Biru (Barat Daya)
		Vector3(-hs, hy, -hs),  # 1: Merah (Barat Laut)
		Vector3(hs, hy, -hs),   # 2: Kuning (Timur Laut)
		Vector3(hs, hy, hs),    # 3: Hijau (Tenggara)
	]
	for c in corners:
		var cv: Vector3 = c as Vector3
		home_slots.append([
			cv + Vector3(-0.48, 0.0, -0.48),
			cv + Vector3(0.48, 0.0, -0.48),
			cv + Vector3(-0.48, 0.0, 0.48),
			cv + Vector3(0.48, 0.0, 0.48),
		])

func _append_square_ring(count: int, half_span: float, y: float, tier_num: int) -> void:
	var per_side: int = maxi(1, count / 4)
	for side in range(4):
		for i in range(per_side):
			var t: float = float(i) / float(per_side)
			var x: float = 0.0
			var z: float = 0.0
			match side:
				0: # Kiri bawah -> kiri atas (naik -Z)
					x = -half_span
					z = lerpf(half_span, -half_span, t)
				1: # Kiri atas -> kanan atas (+X)
					x = lerpf(-half_span, half_span, t)
					z = -half_span
				2: # Kanan atas -> kanan bawah (+Z)
					x = half_span
					z = lerpf(-half_span, half_span, t)
				3: # Kanan bawah -> kiri bawah (-X)
					x = lerpf(half_span, -half_span, t)
					z = half_span
			tile_positions.append(Vector3(x, y, z))
			tile_tiers.append(tier_num)

func progress_to_global_tile(team_idx: int, progress: int) -> int:
	if progress < 0:
		return -1
	if progress >= FINISH_PROGRESS:
		return FINISH_PROGRESS
	var ti: int = clampi(team_idx, 0, 3)
	if progress < RING1_COUNT:
		return (int(TEAM_START_OFFSETS[ti]) + progress) % RING1_COUNT
	elif progress < RING1_COUNT + RING2_COUNT:
		var local2: int = progress - RING1_COUNT
		return RING1_COUNT + ((int(TEAM_RING2_OFFSETS[ti]) + local2) % RING2_COUNT)
	else:
		var local3: int = progress - (RING1_COUNT + RING2_COUNT)
		return RING1_COUNT + RING2_COUNT + ((int(TEAM_RING3_OFFSETS[ti]) + local3) % RING3_COUNT)

func global_tile_to_progress(team_idx: int, global_tile: int) -> int:
	if global_tile < 0:
		return -1
	if global_tile >= FINISH_PROGRESS:
		return FINISH_PROGRESS
	var ti: int = clampi(team_idx, 0, 3)
	if global_tile < RING1_COUNT:
		return (global_tile - int(TEAM_START_OFFSETS[ti]) + RING1_COUNT) % RING1_COUNT
	elif global_tile < RING1_COUNT + RING2_COUNT:
		var g2: int = global_tile - RING1_COUNT
		return RING1_COUNT + ((g2 - int(TEAM_RING2_OFFSETS[ti]) + RING2_COUNT) % RING2_COUNT)
	else:
		var g3: int = global_tile - (RING1_COUNT + RING2_COUNT)
		return RING1_COUNT + RING2_COUNT + ((g3 - int(TEAM_RING3_OFFSETS[ti]) + RING3_COUNT) % RING3_COUNT)

func get_tile_pos(global_tile: int) -> Vector3:
	if global_tile < 0 or global_tile >= tile_positions.size():
		return Vector3.ZERO
	return tile_positions[global_tile] as Vector3

func get_tile_tier(global_tile: int) -> int:
	if global_tile < 0 or global_tile >= tile_tiers.size():
		return 1
	return int(tile_tiers[global_tile])

func get_home_slot_pos(team_idx: int, pawn_idx: int) -> Vector3:
	var ti: int = clampi(team_idx, 0, 3)
	var pi: int = clampi(pawn_idx, 0, 3)
	if ti >= home_slots.size():
		return Vector3.ZERO
	return (home_slots[ti] as Array)[pi] as Vector3

func is_safe_tile(global_tile: int) -> bool:
	return global_tile == FINISH_PROGRESS or safe_tiles.has(global_tile)

func get_special_event(global_tile: int) -> Dictionary:
	if trampolines.has(global_tile):
		var d: Dictionary = (trampolines[global_tile] as Dictionary).duplicate()
		d["type"] = "trampoline"
		return d
	if slides.has(global_tile):
		var d2: Dictionary = (slides[global_tile] as Dictionary).duplicate()
		d2["type"] = "slide"
		return d2
	return {}

func can_move(progress: int, dice_val: int) -> bool:
	if progress >= FINISH_PROGRESS:
		return false
	if progress < 0:
		return dice_val == 6
	return progress + dice_val <= FINISH_PROGRESS

func compute_step_global_path(team_idx: int, from_progress: int, dice_val: int) -> Array:
	var path: Array = []
	if from_progress < 0:
		if dice_val == 6:
			path.append(progress_to_global_tile(team_idx, 0))
		return path
	var target: int = from_progress + dice_val
	if target > FINISH_PROGRESS:
		return path
	for p in range(from_progress + 1, target + 1):
		path.append(progress_to_global_tile(team_idx, p))
	return path
