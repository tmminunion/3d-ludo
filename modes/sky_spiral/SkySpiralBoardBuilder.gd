class_name SkySpiralBoardBuilder
extends RefCounted
const SkySpiralTrackScript = preload("res://modes/sky_spiral/SkySpiralTrackScript.gd")
# SkySpiralBoardBuilder.gd — Builder 3D modular untuk papan bertingkat Sky Spiral.
# Membaca geometri & data dari SkySpiralTrack + JSON map (terpisah dari LudoBoardBuilder.gd).
# Semua material memakai PBR normal estetik tanpa emission glow berlebihan.

const TEAM_COLORS: Array = [
	Color(0.16, 0.52, 0.96), # 0: Biru
	Color(0.92, 0.24, 0.28), # 1: Merah
	Color(0.96, 0.78, 0.16), # 2: Kuning
	Color(0.20, 0.76, 0.36), # 3: Hijau
]

static func _col(hex_str: Variant, fallback: Color) -> Color:
	var s: String = String(hex_str).strip_edges()
	if s.begins_with("#") and (s.length() == 7 or s.length() == 9):
		return Color.html(s)
	return fallback

static func _pbr(c: Color, rough: float = 0.44, metal: float = 0.08, clearcoat: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if clearcoat > 0.01:
		m.clearcoat_enabled = true
		m.clearcoat = clearcoat
		m.clearcoat_roughness = 0.20
	return m

static func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi

static func _add_cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, mat: Material, seg: int = 20) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = seg
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

static func build_arena(parent: Node3D, track) -> Dictionary:
	var root := Node3D.new()
	root.name = "SkySpiralArena"
	parent.add_child(root)

	var pal: Dictionary = track.map_data.get("palette", {}) as Dictionary
	var c_grass: Color = _col(pal.get("grass", "#5ec250"), Color(0.37, 0.76, 0.31))
	var c_stone: Color = _col(pal.get("stone", "#f4efe4"), Color(0.95, 0.94, 0.89))
	var c_stone_alt: Color = _col(pal.get("stone_alt", "#e6dcc8"), Color(0.90, 0.86, 0.78))
	var c_gold: Color = _col(pal.get("gold", "#f0b83a"), Color(0.94, 0.72, 0.23))
	var c_marble: Color = _col(pal.get("marble", "#faf7f0"), Color(0.98, 0.97, 0.94))
	var c_tramp: Color = _col(pal.get("trampoline", "#22d47b"), Color(0.13, 0.83, 0.48))

	var m_grass := _pbr(c_grass, 0.68, 0.0)
	var m_stone := _pbr(c_stone, 0.42, 0.04)
	var m_stone_alt := _pbr(c_stone_alt, 0.44, 0.04)
	var m_gold := _pbr(c_gold, 0.26, 0.76)
	var m_marble := _pbr(c_marble, 0.36, 0.06)
	var m_tramp := _pbr(c_tramp, 0.22, 0.16, 0.65)
	var m_cliff := _pbr(Color(0.68, 0.72, 0.78), 0.72, 0.02)

	_setup_sky_lighting(root, pal)

	# 1. Struktur 3 lantai kuil bertingkat + pilar penyangga
	var tiers: Array = track.map_data.get("tiers", []) as Array
	var y1: float = float((tiers[0] as Dictionary).get("y", 0.0)) if tiers.size() > 0 else 0.0
	var y2: float = float((tiers[1] as Dictionary).get("y", 1.85)) if tiers.size() > 1 else 1.85
	var y3: float = float((tiers[2] as Dictionary).get("y", 3.65)) if tiers.size() > 2 else 3.65
	var ys: float = float((track.map_data.get("summit", {}) as Dictionary).get("y", 5.15))

	# Lantai 1: Plaza Dasar + tebing pulau bawah
	_add_box(root, Vector3(13.8, 0.50, 13.8), Vector3(0.0, y1 - 0.32, 0.0), m_grass)
	_add_box(root, Vector3(14.1, 0.18, 14.1), Vector3(0.0, y1 - 0.14, 0.0), m_gold)
	_add_cyl(root, 6.4, 2.6, 5.2, Vector3(0.0, y1 - 3.15, 0.0), m_cliff, 8)

	# Lantai 2: Balkon Tengah + 4 pilar marmer sudut
	_add_box(root, Vector3(7.0, 0.34, 7.0), Vector3(0.0, y2 - 0.22, 0.0), m_marble)
	_add_box(root, Vector3(7.24, 0.14, 7.24), Vector3(0.0, y2 - 0.12, 0.0), m_gold)
	var p2_h: float = maxf(0.4, y2 - y1 - 0.25)
	for sx in [-2.6, 2.6]:
		for sz in [-2.6, 2.6]:
			_add_cyl(root, 0.28, 0.34, p2_h, Vector3(sx, y1 + p2_h * 0.5 - 0.08, sz), m_marble, 14)

	# Lantai 3: Balkon Atas + dinding kuil tengah
	_add_box(root, Vector3(4.1, 0.32, 4.1), Vector3(0.0, y3 - 0.20, 0.0), m_marble)
	_add_box(root, Vector3(4.32, 0.14, 4.32), Vector3(0.0, y3 - 0.10, 0.0), m_gold)
	var p3_h: float = maxf(0.4, y3 - y2 - 0.20)
	_add_box(root, Vector3(3.1, p3_h, 3.1), Vector3(0.0, y2 + p3_h * 0.5 - 0.06, 0.0), m_marble)

	# Podium Puncak Mahkota (Finish)
	var ps_h: float = maxf(0.4, ys - y3 - 0.12)
	_add_cyl(root, 1.05, 1.28, ps_h, Vector3(0.0, y3 + ps_h * 0.5 - 0.04, 0.0), m_gold, 16)
	_add_cyl(root, 1.15, 1.15, 0.16, Vector3(0.0, ys - 0.08, 0.0), m_marble, 20)
	var crown_node := _build_summit_crown(root, Vector3(0.0, ys + 0.55, 0.0), m_gold)

	# 2. 4 Markas Kastil Warna Tim di sudut Lantai 1
	for ti in range(4):
		var slots: Array = track.home_slots[ti] as Array
		var center: Vector3 = Vector3.ZERO
		for sv in slots:
			center += (sv as Vector3)
		center /= float(maxi(1, slots.size()))
		var tcol: Color = TEAM_COLORS[ti] as Color
		var m_team := _pbr(tcol, 0.36, 0.10)
		var m_team_dark := _pbr(tcol.darkened(0.24), 0.40, 0.12)
		_add_box(root, Vector3(2.35, 0.22, 2.35), Vector3(center.x, y1 - 0.01, center.z), m_team)
		_add_box(root, Vector3(2.05, 0.08, 2.05), Vector3(center.x, y1 + 0.11, center.z), m_marble)
		for cx in [-0.95, 0.95]:
			for cz in [-0.95, 0.95]:
				_add_cyl(root, 0.18, 0.21, 0.46, Vector3(center.x + cx, y1 + 0.23, center.z + cz), m_team_dark, 10)

	# 3. Semua 48 ubin jalur 3 lantai + penanda Safe Star & Trampolin
	var tile_meshes: Array = []
	for gi in range(SkySpiralTrackScript.TOTAL_TRACK_TILES):
		var tp: Vector3 = track.get_tile_pos(gi)
		var mat_t: Material = m_stone if (gi % 2 == 0) else m_stone_alt
		var is_tramp: bool = track.trampolines.has(gi)
		var is_slide: bool = track.slides.has(gi)
		var is_safe: bool = track.is_safe_tile(gi)
		if is_tramp:
			mat_t = m_tramp
		elif is_slide:
			mat_t = _pbr(Color(0.92, 0.34, 0.52), 0.26, 0.12, 0.55)
		elif gi in SkySpiralTrackScript.TEAM_START_OFFSETS:
			var t_idx: int = SkySpiralTrackScript.TEAM_START_OFFSETS.find(gi)
			mat_t = _pbr((TEAM_COLORS[t_idx] as Color).lightened(0.15), 0.34, 0.10)

		var tile_mi := _add_box(root, Vector3(0.96, 0.16, 0.96), Vector3(tp.x, tp.y + 0.06, tp.z), mat_t)
		tile_meshes.append(tile_mi)

		if is_safe and not is_tramp and not is_slide:
			_add_cyl(root, 0.24, 0.24, 0.04, Vector3(tp.x, tp.y + 0.16, tp.z), m_gold, 5)
		if is_tramp:
			_add_cyl(root, 0.38, 0.42, 0.08, Vector3(tp.x, tp.y + 0.18, tp.z), m_gold, 16)

	# 4. Perosotan pelangi melengkung dari setiap slide.from_tile -> slide.to_tile
	var slide_hexes: Array = pal.get("slide_colors", ["#e84a7f", "#f6b23c", "#42c873", "#38a3f1", "#9b64e8"]) as Array
	for from_k in track.slides.keys():
		var from_idx: int = int(from_k)
		var to_idx: int = int((track.slides[from_k] as Dictionary).get("to_tile", 0))
		_build_slide_chute(root, track.get_tile_pos(from_idx), track.get_tile_pos(to_idx), slide_hexes)

	# 5. Pulau langit dekoratif di sekeliling arena
	_build_floating_islands(root, m_grass, m_cliff)

	return {
		"root": root,
		"crown_node": crown_node,
		"tile_meshes": tile_meshes,
	}

static func _build_summit_crown(parent: Node3D, pos: Vector3, m_gold: Material) -> Node3D:
	var crown := Node3D.new()
	crown.name = "SummitCrown"
	crown.position = pos
	parent.add_child(crown)
	_add_cyl(crown, 0.56, 0.48, 0.34, Vector3.ZERO, m_gold, 18)
	var m_gem := _pbr(Color(0.24, 0.78, 0.98), 0.18, 0.20, 0.75)
	for i in range(6):
		var a: float = TAU * float(i) / 6.0
		var p := Vector3(cos(a) * 0.48, 0.28, sin(a) * 0.48)
		_add_cyl(crown, 0.02, 0.14, 0.32, p, m_gold, 6)
		var gem := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.08
		sm.height = 0.16
		gem.mesh = sm
		gem.material_override = m_gem
		gem.position = Vector3(cos(a) * 0.54, 0.02, sin(a) * 0.54)
		crown.add_child(gem)
	return crown

static func _build_slide_chute(parent: Node3D, p_from: Vector3, p_to: Vector3, hex_colors: Array) -> void:
	var steps: int = 12
	var mid: Vector3 = p_from.lerp(p_to, 0.5)
	var out_dir: Vector3 = Vector3(mid.x, 0.0, mid.z).normalized()
	if out_dir.length_squared() < 0.01:
		out_dir = Vector3(1.0, 0.0, 0.0)
	var ctrl: Vector3 = mid + out_dir * 2.1 + Vector3(0.0, 0.45, 0.0)

	for i in range(steps):
		var t0: float = float(i) / float(steps)
		var t1: float = float(i + 1) / float(steps)
		var a: Vector3 = _quad_bezier(p_from, ctrl, p_to, t0) + Vector3(0.0, 0.16, 0.0)
		var b: Vector3 = _quad_bezier(p_from, ctrl, p_to, t1) + Vector3(0.0, 0.16, 0.0)
		var seg_mid: Vector3 = (a + b) * 0.5
		var seg_len: float = a.distance_to(b) + 0.08
		var c_hex: String = String(hex_colors[i % maxi(1, hex_colors.size())])
		var mat_s := _pbr(_col(c_hex, Color(0.92, 0.44, 0.62)), 0.24, 0.10, 0.60)
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.76, 0.12, seg_len)
		seg.mesh = bm
		seg.material_override = mat_s
		seg.position = seg_mid
		parent.add_child(seg)
		if a.distance_to(b) > 0.01:
			seg.look_at(parent.to_global(b), Vector3.UP)

static func _quad_bezier(p0: Vector3, p1: Vector3, p2: Vector3, t: float) -> Vector3:
	var u: float = 1.0 - t
	return u * u * p0 + 2.0 * u * t * p1 + t * t * p2

static func _build_floating_islands(parent: Node3D, m_grass: Material, m_cliff: Material) -> void:
	var spots: Array = [
		[Vector3(-12.5, 2.6, -10.5), 2.4],
		[Vector3(13.0, 3.2, -9.8), 2.6],
		[Vector3(12.2, 0.4, 11.4), 2.0],
		[Vector3(-11.8, -0.4, 10.8), 1.9],
	]
	for sp in spots:
		var pos: Vector3 = (sp as Array)[0] as Vector3
		var rad: float = float((sp as Array)[1])
		_add_cyl(parent, rad, rad * 0.92, 0.55, pos, m_grass, 10)
		_add_cyl(parent, rad * 0.88, rad * 0.22, rad * 1.4, pos + Vector3(0.0, -rad * 0.7 - 0.2, 0.0), m_cliff, 8)

static func _setup_sky_lighting(parent: Node3D, pal: Dictionary) -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var smat := ProceduralSkyMaterial.new()
	smat.sky_top_color = _col(pal.get("sky_top", "#2d89ef"), Color(0.18, 0.54, 0.94))
	smat.sky_horizon_color = _col(pal.get("sky_horizon", "#b8e4ff"), Color(0.72, 0.89, 1.0))
	smat.ground_bottom_color = _col(pal.get("ground_bottom", "#d9f0ff"), Color(0.85, 0.94, 1.0))
	smat.ground_horizon_color = smat.sky_horizon_color
	sky.sky_material = smat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.65
	env.ambient_light_energy = 0.60
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.02
	env.glow_enabled = false
	we.environment = env
	parent.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.97, 0.90)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-48.0, 35.0, 0.0)
	parent.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.78, 0.90, 1.0)
	fill.light_energy = 0.42
	fill.shadow_enabled = false
	fill.rotation_degrees = Vector3(-28.0, -140.0, 0.0)
	parent.add_child(fill)
