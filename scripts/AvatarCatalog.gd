extends RefCounted
# AvatarCatalog.gd — Katalog 50 Avatar Profil (5 Tab × 10 Avatar) & 6 Bingkai Neon.
# Sebagian avatar dikunci sebagai hadiah (GIFT / MISI / RANK / EVENT) untuk dibuka nanti.
# Hybrid: bundel lokal res://assets/avatars/ + fallback cache user://avatar_cache/.

const AVATAR_DIR: String = "res://assets/avatars"
const CACHE_DIR: String = "user://avatar_cache"
const DEFAULT_AVATAR: String = "av_01"
const DEFAULT_FRAME: String = "cyan"

const RARITY_COLORS: Dictionary = {
	"COMMON": Color(0.56, 0.72, 0.90),
	"RARE":   Color(0.20, 0.86, 1.00),
	"EPIC":   Color(0.76, 0.34, 1.00),
	"LEGEND": Color(1.00, 0.80, 0.16),
}

# 5 Tab × 10 Avatar = 50 Avatar (ringan tanpa scroll panjang)
const TABS: Array = [
	{"id": "starter",  "label": "STARTER",  "start": 0,  "count": 10, "col": Color(0.56, 0.78, 0.98)},
	{"id": "tactical", "label": "TACTICAL", "start": 10, "count": 10, "col": Color(0.20, 0.86, 1.00)},
	{"id": "mecha",    "label": "MECHA",    "start": 20, "count": 10, "col": Color(0.18, 0.94, 0.62)},
	{"id": "elite",    "label": "ELITE",    "start": 30, "count": 10, "col": Color(0.78, 0.36, 1.00)},
	{"id": "legend",   "label": "LEGEND",   "start": 40, "count": 10, "col": Color(1.00, 0.80, 0.16)},
]

const FRAMES: Array = [
	{"id": "cyan",    "name": "Cyber Cyan",   "col": Color(0.18, 0.88, 1.00)},
	{"id": "gold",    "name": "Champion",     "col": Color(1.00, 0.80, 0.16)},
	{"id": "crimson", "name": "Crimson",      "col": Color(0.98, 0.24, 0.32)},
	{"id": "emerald", "name": "Neon Pulse",   "col": Color(0.14, 0.94, 0.56)},
	{"id": "violet",  "name": "Void Violet",  "col": Color(0.78, 0.30, 1.00)},
	{"id": "blaze",   "name": "Solar Blaze",  "col": Color(1.00, 0.52, 0.12)},
]

const AVATARS: Array = [
	# TAB 1: STARTER (av_01..av_10) — 10 terbuka gratis
	{"id": "av_01", "name": "Raja Dadu",        "rarity": "COMMON"},
	{"id": "av_02", "name": "Ksatria Merah",    "rarity": "COMMON"},
	{"id": "av_03", "name": "Ninja Hijau",      "rarity": "COMMON"},
	{"id": "av_04", "name": "Kapten Biru",      "rarity": "COMMON"},
	{"id": "av_05", "name": "Bintang Kuning",   "rarity": "COMMON"},
	{"id": "av_06", "name": "Penyihir Dadu",    "rarity": "COMMON"},
	{"id": "av_07", "name": "Ratu Permata",     "rarity": "COMMON"},
	{"id": "av_08", "name": "Juara Cyber",      "rarity": "COMMON"},
	{"id": "av_09", "name": "Bajak Dadu",       "rarity": "COMMON"},
	{"id": "av_10", "name": "Pion Mecha",       "rarity": "COMMON"},
	# TAB 2: TACTICAL (av_11..av_20) — 6 terbuka, 4 Gift terkunci
	{"id": "av_11", "name": "Ninja Dadu",       "rarity": "RARE"},
	{"id": "av_12", "name": "Samurai Api",    "rarity": "RARE"},
	{"id": "av_13", "name": "Penembak Es",    "rarity": "RARE"},
	{"id": "av_14", "name": "Alkemis Neon",  "rarity": "RARE"},
	{"id": "av_15", "name": "Kapten Plasma",   "rarity": "RARE"},
	{"id": "av_16", "name": "Punker Dadu",     "rarity": "RARE"},
	{"id": "av_17", "name": "Komando Gurun",  "rarity": "RARE", "gift_tag": "GIFT"},
	{"id": "av_18", "name": "Astronot Ludo",    "rarity": "RARE", "gift_tag": "GIFT"},
	{"id": "av_19", "name": "Korsair Emas",   "rarity": "RARE", "gift_tag": "GIFT"},
	{"id": "av_20", "name": "Pemburu Rimba",    "rarity": "RARE", "gift_tag": "GIFT"},
	# TAB 3: MECHA (av_21..av_30) — 5 terbuka, 5 Gift Misi terkunci
	{"id": "av_21", "name": "Mecha Pion-01",    "rarity": "RARE"},
	{"id": "av_22", "name": "Mecha Merah",    "rarity": "RARE"},
	{"id": "av_23", "name": "DJ Dadu",      "rarity": "RARE"},
	{"id": "av_24", "name": "Striker Dadu",     "rarity": "RARE"},
	{"id": "av_25", "name": "Raja Drift",       "rarity": "RARE"},
	{"id": "av_26", "name": "Penempa Lava",      "rarity": "EPIC", "gift_tag": "GIFT MISI"},
	{"id": "av_27", "name": "Kitsune Cyber",    "rarity": "EPIC", "gift_tag": "GIFT MISI"},
	{"id": "av_28", "name": "Valkyrie Es",   "rarity": "EPIC", "gift_tag": "GIFT MISI"},
	{"id": "av_29", "name": "Hantu Dadu",   "rarity": "EPIC", "gift_tag": "GIFT MISI"},
	{"id": "av_30", "name": "Shogun Petir",   "rarity": "EPIC", "gift_tag": "GIFT MISI"},
	# TAB 4: ELITE (av_31..av_40) — 3 terbuka, 7 Gift Rank terkunci
	{"id": "av_31", "name": "Serigala Neon",        "rarity": "EPIC"},
	{"id": "av_32", "name": "Ksatria Emas",    "rarity": "EPIC"},
	{"id": "av_33", "name": "Penyihir Bintang",      "rarity": "EPIC"},
	{"id": "av_34", "name": "Viper Hijau",      "rarity": "EPIC", "gift_tag": "GIFT RANK"},
	{"id": "av_35", "name": "Idola Bintang",   "rarity": "EPIC", "gift_tag": "GIFT RANK"},
	{"id": "av_36", "name": "Titan Obsidian",   "rarity": "EPIC", "gift_tag": "GIFT RANK"},
	{"id": "av_37", "name": "Pion Bio",       "rarity": "EPIC", "gift_tag": "GIFT RANK"},
	{"id": "av_38", "name": "Trisula Laut",     "rarity": "EPIC", "gift_tag": "GIFT RANK"},
	{"id": "av_39", "name": "Ace Steampunk",    "rarity": "EPIC", "gift_tag": "GIFT RANK"},
	{"id": "av_40", "name": "Panda Cyber",      "rarity": "EPIC", "gift_tag": "GIFT RANK"},
	# TAB 5: LEGEND (av_41..av_50) — 2 terbuka, 8 Gift Event terkunci
	{"id": "av_41", "name": "Kaisar Ludo",     "rarity": "LEGEND"},
	{"id": "av_42", "name": "Penguasa Gelap",   "rarity": "LEGEND"},
	{"id": "av_43", "name": "Naga Kosmik",    "rarity": "LEGEND", "gift_tag": "GIFT EVENT"},
	{"id": "av_44", "name": "Phoenix Surya",    "rarity": "LEGEND", "gift_tag": "GIFT EVENT"},
	{"id": "av_45", "name": "Glitch Nol",      "rarity": "LEGEND", "gift_tag": "GIFT EVENT"},
	{"id": "av_46", "name": "Master Berlian",   "rarity": "LEGEND", "gift_tag": "GIFT EVENT"},
	{"id": "av_47", "name": "Mecha Inferno",    "rarity": "LEGEND", "gift_tag": "GIFT EVENT"},
	{"id": "av_48", "name": "Malaikat Langit",  "rarity": "LEGEND", "gift_tag": "GIFT EVENT"},
	{"id": "av_49", "name": "Assassin Void",    "rarity": "LEGEND", "gift_tag": "GIFT EVENT"},
	{"id": "av_50", "name": "Juara Agung",   "rarity": "LEGEND", "gift_tag": "GIFT EVENT"},
	# TAB 6: KOLEKSI SPESIAL 3D CHIBI (av_51..av_68) — 18 avatar terbuka gratis
	{"id": "av_51", "name": "Black Peach",       "rarity": "EPIC"},
	{"id": "av_52", "name": "Red Dice Warrior",  "rarity": "RARE"},
	{"id": "av_53", "name": "DarkGloss Cyber",   "rarity": "RARE"},
	{"id": "av_54", "name": "Rahwana Alengka",   "rarity": "LEGEND"},
	{"id": "av_55", "name": "Dewi Shinta",       "rarity": "LEGEND"},
	{"id": "av_56", "name": "Ksatria Cahaya",    "rarity": "EPIC"},
	{"id": "av_57", "name": "Cleopatra",         "rarity": "LEGEND"},
	{"id": "av_58", "name": "Medusa",            "rarity": "LEGEND"},
	{"id": "av_59", "name": "Athena",            "rarity": "EPIC"},
	{"id": "av_60", "name": "Putri Aurora",      "rarity": "EPIC"},
	{"id": "av_61", "name": "Freya",             "rarity": "LEGEND"},
	{"id": "av_62", "name": "Artemis",           "rarity": "EPIC"},
	{"id": "av_63", "name": "Srikandi Panah",    "rarity": "LEGEND"},
	{"id": "av_64", "name": "Dewi Sri",          "rarity": "EPIC"},
	{"id": "av_65", "name": "Putri Kencana",     "rarity": "RARE"},
	{"id": "av_66", "name": "Ratu Samudra",      "rarity": "LEGEND"},
	{"id": "av_67", "name": "Putri Mawar",       "rarity": "RARE"},
	{"id": "av_68", "name": "Penari Merak",      "rarity": "EPIC"},
	{"id": "av_69", "name": "Naga Mungil",     "rarity": "LEGEND", "locked": false},
	{"id": "av_70", "name": "Idola Bintang",  "rarity": "LEGEND", "locked": false},
	{"id": "av_71", "name": "Penyihir Cyber", "rarity": "LEGEND", "locked": false},
	{"id": "av_72", "name": "Pro Gamer Girl", "rarity": "ELITE", "locked": false},
	{"id": "av_73", "name": "Luna Astronot",  "rarity": "LEGEND", "locked": false},
	{"id": "av_74", "name": "DJ Aurora",      "rarity": "ELITE", "locked": false},
	{"id": "av_75", "name": "Mecha Nova",     "rarity": "LEGEND", "locked": false},
	{"id": "av_76", "name": "Putri Sakura",   "rarity": "LEGEND", "locked": false},
	{"id": "av_77", "name": "Ratu Es",        "rarity": "LEGEND", "locked": false},
	{"id": "av_78", "name": "Peri Hutan",     "rarity": "ELITE", "locked": false},
	{"id": "av_79", "name": "Barista Kopi",   "rarity": "ELITE", "locked": false},
	{"id": "av_80", "name": "Kapten Ruby",    "rarity": "LEGEND", "locked": false},
	{"id": "av_81", "name": "Penyihir Bulan", "rarity": "LEGEND", "locked": false},
	{"id": "av_82", "name": "Lady Velvet",     "rarity": "LEGEND", "locked": false},
	{"id": "av_83", "name": "Ratu Gagak",      "rarity": "LEGEND", "locked": false},
	{"id": "av_84", "name": "Mawar Kelam",     "rarity": "ELITE", "locked": false},
	{"id": "av_85", "name": "Boneka Porselen", "rarity": "LEGEND", "locked": false},
	{"id": "av_86", "name": "Biola Malam",     "rarity": "LEGEND", "locked": false},
	{"id": "av_87", "name": "Lentera Senja",   "rarity": "ELITE", "locked": false},
	{"id": "av_88", "name": "Kupu Malam",      "rarity": "LEGEND", "locked": false},
	{"id": "av_89", "name": "Jam Antik",       "rarity": "ELITE", "locked": false},
	{"id": "av_90", "name": "Payung Renda",    "rarity": "LEGEND", "locked": false},
	{"id": "av_91", "name": "Putri Kecubung",  "rarity": "LEGEND", "locked": false},
]

static var _tex_cache: Dictionary = {}

static func load_avatar(avatar_id: String) -> Texture2D:
	var aid: String = avatar_id if avatar_id != "" else DEFAULT_AVATAR
	if _tex_cache.has(aid):
		return _tex_cache[aid]
	var res_path: String = "%s/%s.png" % [AVATAR_DIR, aid]
	if ResourceLoader.exists(res_path):
		var t := load(res_path) as Texture2D
		if t != null:
			_tex_cache[aid] = t
			return t
	# Fallback hybrid: cek cache lokal untuk avatar yang diunduh dari server
	var cache_path: String = "%s/%s.png" % [CACHE_DIR, aid]
	if FileAccess.file_exists(cache_path):
		var img := Image.new()
		if img.load(cache_path) == OK:
			var it := ImageTexture.create_from_image(img)
			_tex_cache[aid] = it
			return it
	if aid != DEFAULT_AVATAR:
		return load_avatar(DEFAULT_AVATAR)
	return null


static func _get_dlc_manager() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("DlcManager")
	return null

static func get_lock_info(avatar_id: String) -> Dictionary:
	var aid: String = avatar_id.strip_edges().to_lower()
	var dlc: Node = _get_dlc_manager()
	if dlc != null and dlc.has_method("get_package") and dlc.has_method("get_lock_info"):
		for cand_id in ["avatar_" + aid, aid]:
			var ov_pkg: Dictionary = dlc.call("get_package", cand_id) as Dictionary
			if not ov_pkg.is_empty():
				var ov_info: Dictionary = (dlc.call("get_lock_info", cand_id) as Dictionary).duplicate()
				ov_info["buy_id"] = "dlc_" + cand_id
				return ov_info
	return {"unlocked": true, "unlock_type": "free", "badge": "", "hint": "", "cost_vp": 0, "can_buy": false, "buy_id": ""}

static func _apply_live_meta(raw: Dictionary) -> Dictionary:
	var out: Dictionary = raw.duplicate(true)
	var dlc: Node = _get_dlc_manager()
	if dlc == null:
		return out
	var aid: String = String(out.get("id", "")).strip_edges().to_lower()
	if dlc.has_method("get_item_meta"):
		var meta: Dictionary = dlc.call("get_item_meta", "avatar_" + aid) as Dictionary
		if not meta.is_empty():
			var ov_name: String = String(meta.get("name", meta.get("title", ""))).strip_edges()
			if ov_name != "":
				out["name"] = ov_name
				out["title"] = ov_name
			var ov_rar: String = String(meta.get("rarity", "")).strip_edges().to_upper()
			if ov_rar != "":
				out["rarity"] = ov_rar
			if meta.has("scale"):
				out["scale"] = clampf(float(meta["scale"]), 0.25, 3.0)
			if meta.has("hidden"):
				out["hidden"] = bool(meta["hidden"])
	var li: Dictionary = get_lock_info(aid)
	if not bool(li.get("unlocked", true)):
		out["locked"] = true
		out["unlock_hint"] = String(li.get("hint", ""))
		out["can_buy"] = bool(li.get("can_buy", false))
		out["buy_id"] = String(li.get("buy_id", "dlc_avatar_" + aid))
		var bdg: String = String(li.get("badge", "")).strip_edges()
		if bdg != "":
			out["gift_tag"] = bdg
	else:
		out["locked"] = false
	return out

static func get_info(avatar_id: String) -> Dictionary:
	for a in AVATARS:
		if String(a["id"]) == avatar_id:
			return _apply_live_meta(a)
	return _apply_live_meta(AVATARS[0])

static func is_default_locked(avatar_id: String) -> bool:
	return bool(get_info(avatar_id).get("locked", false))

static func gift_tag(avatar_id: String) -> String:
	return String(get_info(avatar_id).get("gift_tag", "GIFT"))

static func get_tab_avatars(tab_idx: int) -> Array:
	var idx: int = clampi(tab_idx, 0, TABS.size() - 1)
	var t: Dictionary = TABS[idx]
	var start: int = int(t["start"])
	var end: int = mini(start + int(t["count"]), AVATARS.size())
	var out: Array = []
	for i in range(start, end):
		var item: Dictionary = _apply_live_meta(AVATARS[i])
		if not bool(item.get("hidden", false)):
			out.append(item)
	return out

static func find_tab_index(avatar_id: String) -> int:
	for i in range(AVATARS.size()):
		if String(AVATARS[i]["id"]) == avatar_id:
			return clampi(int(i / 10), 0, TABS.size() - 1)
	return 0

static func default_unlocked_ids() -> Array:
	var out: Array = []
	for a in AVATARS:
		var aid: String = String(a["id"])
		if not is_default_locked(aid):
			out.append(aid)
	return out

static func rarity_color(rarity: String) -> Color:
	return RARITY_COLORS.get(rarity, RARITY_COLORS["COMMON"])

static func frame_color(frame_id: String) -> Color:
	for f in FRAMES:
		if String(f["id"]) == frame_id:
			return f["col"]
	return FRAMES[0]["col"]
