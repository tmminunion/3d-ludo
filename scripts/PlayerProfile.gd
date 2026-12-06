extends RefCounted
# PlayerProfile.gd — profil pemain lokal (tanpa login): nama, level, avatar_id, frame_id & avatar gift unlock.
# Disimpan di user://profile.cfg. Pada install pertama, langsung mengacak gamertag lokal,
# avatar terbuka, dan bingkai neon (0 ms tanpa jeda) lalu disinkronkan ke /api/bootstrap.

const AvatarCatalog = preload("res://scripts/AvatarCatalog.gd")

const PATH: String = "user://profile.cfg"
const DEFAULT_NAME: String = "Cup Buddy"
const DEFAULT_LEVEL: int = 1
const DEFAULT_AVATAR: String = "av_01"
const DEFAULT_FRAME: String = "cyan"
const DEFAULT_PAWN: String = "classic_buddy"
const DEFAULT_DICE: String = "classic"
const DEFAULT_FLAG: String = "classic"
const MAX_NAME: int = 14

const LOCAL_PREFIXES: Array = [
	"Cyber", "Neon", "Turbo", "Blaze", "Frost", "Apex",
	"Nova", "Vortex", "Hyper", "Omega", "Shadow", "Volt",
]
const LOCAL_CORES: Array = [
	"Striker", "Viper", "Wolf", "Falcon", "Mecha", "Titan",
	"Kitsune", "Rider", "Ace", "Spark", "Ronin", "Knight",
]

static var _init_checked: bool = false

static func roll_local_nickname() -> String:
	var p: String = String(LOCAL_PREFIXES[randi() % LOCAL_PREFIXES.size()])
	var c: String = String(LOCAL_CORES[randi() % LOCAL_CORES.size()])
	var base: String = (p + c).substr(0, MAX_NAME)
	if base.length() <= MAX_NAME - 2 and (randi() % 2) == 0:
		base += str(10 + (randi() % 90))
	return base.substr(0, MAX_NAME)

static func roll_random_avatar_id() -> String:
	var pool: Array = AvatarCatalog.default_unlocked_ids()
	if pool.is_empty():
		return DEFAULT_AVATAR
	return String(pool[randi() % pool.size()])

static func roll_random_frame_id() -> String:
	if AvatarCatalog.FRAMES.is_empty():
		return DEFAULT_FRAME
	var f: Dictionary = AvatarCatalog.FRAMES[randi() % AvatarCatalog.FRAMES.size()]
	return String(f.get("id", DEFAULT_FRAME))

static func roll_random_pawn_id() -> String:
	var pc_res: Variant = ResourceLoader.load("res://scripts/PawnCatalog.gd")
	if pc_res != null and pc_res.has_method("all_pawns"):
		var pool: Array = []
		for p_v in pc_res.call("all_pawns"):
			if p_v is Dictionary:
				var pd: Dictionary = p_v as Dictionary
				var pid: String = String(pd.get("id", "")).strip_edges()
				if pid != "" and bool(pd.get("installed", false)) and not bool(pd.get("locked", false)):
					pool.append(pid)
		if not pool.is_empty():
			return String(pool[randi() % pool.size()])
	return DEFAULT_PAWN

static func roll_random_dice_id() -> String:
	var lc_res: Variant = ResourceLoader.load("res://modes/ludo/LudoCatalog.gd")
	if lc_res != null:
		var order_v: Variant = lc_res.get("BUILTIN_DICE_ORDER")
		if order_v is Array:
			var pool: Array = []
			for did_v in (order_v as Array):
				var did: String = String(did_v).strip_edges().to_lower()
				if did == "":
					continue
				var ok: bool = true
				if lc_res.has_method("get_dice_lock_info"):
					var li: Dictionary = lc_res.call("get_dice_lock_info", did) as Dictionary
					ok = bool(li.get("unlocked", true))
				if ok:
					pool.append(did)
			if not pool.is_empty():
				return String(pool[randi() % pool.size()])
	return DEFAULT_DICE

static func roll_random_flag_id() -> String:
	var lc_res: Variant = ResourceLoader.load("res://modes/ludo/LudoCatalog.gd")
	if lc_res != null:
		var order_v: Variant = lc_res.get("BUILTIN_FLAG_ORDER")
		if order_v is Array:
			var pool: Array = []
			for fid_v in (order_v as Array):
				var fid: String = String(fid_v).strip_edges().to_lower()
				if fid == "":
					continue
				var ok: bool = true
				if lc_res.has_method("get_flag_lock_info"):
					var li: Dictionary = lc_res.call("get_flag_lock_info", fid) as Dictionary
					ok = bool(li.get("unlocked", true))
				if ok:
					pool.append(fid)
			if not pool.is_empty():
				return String(pool[randi() % pool.size()])
	return DEFAULT_FLAG

static func ensure_initialized() -> void:
	if _init_checked:
		return
	_init_checked = true
	if FileAccess.file_exists(PATH):
		# Pastikan akun tamu yang belum pernah memilih pion/dadu/bendera juga terisi acak
		var existing := ConfigFile.new()
		if existing.load(PATH) == OK and bool(existing.get_value("profile", "auto_generated", false)):
			var dirty: bool = false
			randomize()
			if not existing.has_section_key("profile", "pawn_id"):
				existing.set_value("profile", "pawn_id", roll_random_pawn_id())
				dirty = true
			if not existing.has_section_key("profile", "dice_id"):
				existing.set_value("profile", "dice_id", roll_random_dice_id())
				dirty = true
			if not existing.has_section_key("profile", "flag_id"):
				existing.set_value("profile", "flag_id", roll_random_flag_id())
				dirty = true
			if dirty:
				existing.save(PATH)
		return
	randomize()
	var c := ConfigFile.new()
	c.set_value("profile", "name", roll_local_nickname())
	c.set_value("profile", "level", DEFAULT_LEVEL)
	c.set_value("profile", "avatar_id", roll_random_avatar_id())
	c.set_value("profile", "frame_id", roll_random_frame_id())
	c.set_value("profile", "pawn_id", roll_random_pawn_id())
	c.set_value("profile", "dice_id", roll_random_dice_id())
	c.set_value("profile", "flag_id", roll_random_flag_id())
	c.set_value("profile", "auto_generated", true)
	c.set_value("profile", "server_bootstrapped", false)
	c.save(PATH)

static func _cfg() -> ConfigFile:
	ensure_initialized()
	var c := ConfigFile.new()
	c.load(PATH)
	return c

static func player_name() -> String:
	var n: String = String(_cfg().get_value("profile", "name", DEFAULT_NAME)).strip_edges()
	return n if n != "" else DEFAULT_NAME

static func set_player_name(n: String) -> void:
	var clean: String = n.strip_edges().substr(0, MAX_NAME)
	if clean == "":
		clean = DEFAULT_NAME
	var c := _cfg()
	c.set_value("profile", "name", clean)
	c.set_value("profile", "level", level())
	c.set_value("profile", "auto_generated", false)
	c.set_value("profile", "server_bootstrapped", true)
	c.save(PATH)

static func is_auto_generated() -> bool:
	return bool(_cfg().get_value("profile", "auto_generated", false))

static func needs_server_bootstrap() -> bool:
	var c := _cfg()
	return bool(c.get_value("profile", "auto_generated", false)) and not bool(c.get_value("profile", "server_bootstrapped", false))

static func apply_bootstrapped_profile(n: String, aid: String, fid: String, server_done: bool = true) -> void:
	var c := _cfg()
	var clean_n: String = n.strip_edges().substr(0, MAX_NAME)
	if clean_n != "":
		c.set_value("profile", "name", clean_n)
	var clean_a: String = aid.strip_edges()
	if clean_a != "":
		if AvatarCatalog.is_default_locked(clean_a):
			var cur_u: Array = Array(c.get_value("unlocks", "avatars", []))
			if not cur_u.has(clean_a):
				cur_u.append(clean_a)
				c.set_value("unlocks", "avatars", cur_u)
		c.set_value("profile", "avatar_id", clean_a)
	var clean_f: String = fid.strip_edges()
	if clean_f != "":
		c.set_value("profile", "frame_id", clean_f)
	c.set_value("profile", "level", maxi(1, int(c.get_value("profile", "level", DEFAULT_LEVEL))))
	c.set_value("profile", "auto_generated", true)
	c.set_value("profile", "server_bootstrapped", server_done)
	c.save(PATH)

static func unlocked_gift_avatars() -> Array:
	var raw = _cfg().get_value("unlocks", "avatars", [])
	return Array(raw) if raw is Array or raw is PackedStringArray else []

static func is_avatar_unlocked(aid: String) -> bool:
	var clean: String = aid.strip_edges()
	if clean == "":
		return true
	if not AvatarCatalog.is_default_locked(clean):
		return true
	if clean == avatar_id():
		return true
	return unlocked_gift_avatars().has(clean)

static func unlock_avatar(aid: String) -> void:
	var clean: String = aid.strip_edges()
	if clean == "":
		return
	var c := _cfg()
	var raw = c.get_value("unlocks", "avatars", [])
	var arr: Array = Array(raw) if raw is Array or raw is PackedStringArray else []
	if not arr.has(clean):
		arr.append(clean)
		c.set_value("unlocks", "avatars", arr)
		c.save(PATH)

static func unlocked_boards() -> Array:
	var raw = _cfg().get_value("unlocks", "boards", [])
	return Array(raw) if raw is Array or raw is PackedStringArray else []

static func is_board_unlocked(bid: String) -> bool:
	var clean: String = bid.strip_edges().to_lower()
	if clean == "":
		return true
	return unlocked_boards().has(clean)

static func unlock_board(bid: String) -> void:
	var clean: String = bid.strip_edges().to_lower()
	if clean == "":
		return
	var c := _cfg()
	var raw = c.get_value("unlocks", "boards", [])
	var arr: Array = Array(raw) if raw is Array or raw is PackedStringArray else []
	if not arr.has(clean):
		arr.append(clean)
		c.set_value("unlocks", "boards", arr)
		c.save(PATH)

static func unlocked_avatar_count() -> int:
	var cnt: int = 0
	for av in AvatarCatalog.AVATARS:
		if is_avatar_unlocked(String(av["id"])):
			cnt += 1
	return cnt

static func avatar_id() -> String:
	var a: String = String(_cfg().get_value("profile", "avatar_id", DEFAULT_AVATAR)).strip_edges()
	return a if a != "" else DEFAULT_AVATAR

static func set_avatar_id(aid: String) -> void:
	var clean: String = aid.strip_edges()
	if clean == "":
		clean = DEFAULT_AVATAR
	var c := _cfg()
	c.set_value("profile", "avatar_id", clean)
	c.save(PATH)

static func frame_id() -> String:
	var f: String = String(_cfg().get_value("profile", "frame_id", DEFAULT_FRAME)).strip_edges()
	return f if f != "" else DEFAULT_FRAME

static func set_frame_id(fid: String) -> void:
	var clean: String = fid.strip_edges()
	if clean == "":
		clean = DEFAULT_FRAME
	var c := _cfg()
	c.set_value("profile", "frame_id", clean)
	c.save(PATH)

static func _get_ranking() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("/root/RankingClient")
	return null

static func level() -> int:
	var rc: Node = _get_ranking()
	if rc != null and rc.has_method("get_player_level"):
		return maxi(1, int(rc.call("get_player_level")))
	return maxi(1, int(_cfg().get_value("profile", "level", DEFAULT_LEVEL)))

static func rank_title() -> String:
	var rc: Node = _get_ranking()
	if rc != null and "tier" in rc:
		var t: String = String(rc.get("tier")).strip_edges()
		if t != "":
			return t
	return "Prajurit"

static func vp_total() -> int:
	var rc: Node = _get_ranking()
	if rc != null and "vp_total" in rc:
		return maxi(0, int(rc.get("vp_total")))
	return 0

static func rank_points() -> int:
	var rc: Node = _get_ranking()
	if rc != null and "rank_points" in rc:
		return maxi(0, int(rc.get("rank_points")))
	return 0

static func pawn_id() -> String:
	var v: String = String(_cfg().get_value("profile", "pawn_id", DEFAULT_PAWN)).strip_edges()
	return v if v != "" else DEFAULT_PAWN

static func set_pawn_id(pid: String) -> void:
	var clean: String = pid.strip_edges()
	if clean == "":
		clean = DEFAULT_PAWN
	var c := _cfg()
	c.set_value("profile", "pawn_id", clean)
	c.save(PATH)

static func dice_id() -> String:
	var v: String = String(_cfg().get_value("profile", "dice_id", DEFAULT_DICE)).strip_edges().to_lower()
	return v if v != "" else DEFAULT_DICE

static func set_dice_id(did: String) -> void:
	var clean: String = did.strip_edges().to_lower()
	if clean == "":
		clean = DEFAULT_DICE
	var c := _cfg()
	c.set_value("profile", "dice_id", clean)
	c.save(PATH)

static func flag_id() -> String:
	var v: String = String(_cfg().get_value("profile", "flag_id", DEFAULT_FLAG)).strip_edges().to_lower()
	return v if v != "" else DEFAULT_FLAG

static func set_flag_id(fid: String) -> void:
	var clean: String = fid.strip_edges().to_lower()
	if clean == "":
		clean = DEFAULT_FLAG
	var c := _cfg()
	c.set_value("profile", "flag_id", clean)
	c.save(PATH)

const DAILY_REWARDS: Array = [50, 75, 100, 125, 150, 200, 350]

static func today_key() -> String:
	var dt: Dictionary = Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [int(dt.get("year", 2026)), int(dt.get("month", 1)), int(dt.get("day", 1))]

static func daily_status() -> Dictionary:
	var c := _cfg()
	var last_d: String = String(c.get_value("daily", "last_day", ""))
	var claimed_cnt: int = clampi(int(c.get_value("daily", "claimed_count", 0)), 0, 7)
	var today: String = today_key()
	var can_claim: bool = (last_d != today)
	var next_idx: int = (claimed_cnt % 7) if can_claim else maxi(0, (claimed_cnt - 1) % 7)
	return {
		"can_claim": can_claim,
		"day_index": next_idx,
		"claimed_count": claimed_cnt,
		"today_vp": int(DAILY_REWARDS[next_idx]),
	}

static func claim_daily_reward() -> Dictionary:
	var st: Dictionary = daily_status()
	if not bool(st.get("can_claim", false)):
		return {"ok": false, "day": int(st["day_index"]) + 1, "vp": 0, "bonus_dice": false}
	var idx: int = int(st["day_index"])
	var vp: int = int(DAILY_REWARDS[idx])
	var new_cnt: int = idx + 1
	var c := _cfg()
	c.set_value("daily", "last_day", today_key())
	c.set_value("daily", "claimed_count", new_cnt)
	c.save(PATH)
	return {"ok": true, "day": new_cnt, "vp": vp, "bonus_dice": (new_cnt == 7)}

const TITLE_CATALOG: Array = [
	{"id": "pemula_dadu", "name": "Pemula Dadu", "req": "Gratis"},
	{"id": "penantang_papan", "name": "Penantang Papan", "req": "Main 3x"},
	{"id": "juara_ludo", "name": "Juara Ludo", "req": "Menang 1x"},
	{"id": "pemburu_pion", "name": "Pemburu Pion", "req": "Menang 5x"},
	{"id": "raja_enam", "name": "Raja Dadu 6", "req": "Menang 15x"},
	{"id": "ksatria_arena", "name": "Ksatria Arena", "req": "Rank 30 PTS"},
	{"id": "sultan_vp", "name": "Sultan VP", "req": "500 VP"},
	{"id": "legenda_ludo", "name": "Legenda 3D Ludo", "req": "Rank 150 PTS"},
]

static func title_id() -> String:
	var v: String = String(_cfg().get_value("profile", "title_id", "pemula_dadu")).strip_edges().to_lower()
	return v if v != "" else "pemula_dadu"

static func set_title_id(tid: String) -> void:
	var clean: String = tid.strip_edges().to_lower()
	if clean == "":
		clean = "pemula_dadu"
	var c := _cfg()
	c.set_value("profile", "title_id", clean)
	c.save(PATH)

static func unlocked_titles(matches: int, wins: int, rp: int, vp: int) -> Array:
	var out: Array = []
	for t_v in TITLE_CATALOG:
		var t: Dictionary = t_v as Dictionary
		var tid: String = String(t["id"])
		var ok: bool = false
		match tid:
			"pemula_dadu": ok = true
			"penantang_papan": ok = matches >= 3
			"juara_ludo": ok = wins >= 1
			"pemburu_pion": ok = wins >= 5
			"raja_enam": ok = wins >= 15
			"ksatria_arena": ok = rp >= 30
			"sultan_vp": ok = vp >= 500
			"legenda_ludo": ok = rp >= 150
		if ok:
			out.append(t)
	if out.is_empty():
		out.append(TITLE_CATALOG[0])
	return out

static func active_title_name(matches: int, wins: int, rp: int, vp: int) -> String:
	var cur: String = title_id()
	var unlocked: Array = unlocked_titles(matches, wins, rp, vp)
	for t_v in unlocked:
		var t: Dictionary = t_v as Dictionary
		if String(t["id"]) == cur:
			return String(t["name"])
	return String((unlocked[0] as Dictionary)["name"])
