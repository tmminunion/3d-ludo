extends RefCounted
# PawnCatalog.gd — Katalog Karakter Pion 3D (.glb) Hybrid: Core Bawaan + Global DLC (kind="pawn").
# Memuat res://assets/pawns/*.glb & user://dlc/pawns/*.glb secara dinamis via GLTFDocument + cache.

const DEFAULT_PAWN_ID: String = "classic_buddy"

const CORE_PAWNS: Array = [
	{
		"id": "classic_buddy",
		"name": "Buddy Klasik",
		"desc": "Pion 3D klasik bawaan dengan gaya ikonik 3D Ludo.",
		"rarity": "COMMON",
		"source": "core",
		"glb_path": "res://assets/models/buddy.glb",
		"thumb_path": "res://assets/avatars/av_04.png",
		"scale": 0.45,
		"rot_y": PI,
		"is_buddy": true,
	},
	{
		"id": "raja_dadu",
		"name": "Raja Dadu",
		"desc": "Pion kerajaan bermahkota emas dengan dadu neon biru.",
		"rarity": "RARE",
		"source": "core",
		"glb_path": "res://assets/pawns/raja_dadu.glb",
		"thumb_path": "res://assets/avatars/av_01.png",
		"scale": 0.91,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "ksatria_merah",
		"name": "Ksatria Cyber",
		"desc": "Pion ksatria berhelm futuristik dengan visor neon cyan.",
		"rarity": "RARE",
		"source": "core",
		"glb_path": "res://assets/pawns/ksatria_merah.glb",
		"thumb_path": "res://assets/avatars/av_02.png",
		"scale": 0.94,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "ninja_hijau",
		"name": "Ninja Bintang",
		"desc": "Pion shinobi lincah berikat kepala & lencana bintang emas.",
		"rarity": "RARE",
		"source": "core",
		"glb_path": "res://assets/pawns/ninja_hijau.glb",
		"thumb_path": "res://assets/avatars/av_03.png",
		"scale": 1.11,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "penyihir_dadu",
		"name": "Penyihir Dadu",
		"desc": "Pion penyihir bertopi neon dengan dadu melayang.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/penyihir_dadu.glb",
		"thumb_path": "res://assets/avatars/av_06.png",
		"scale": 0.81,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "pion_mecha",
		"name": "Pion Mecha",
		"desc": "Pion robot futuristik berlapis putih mutiara & antena LED.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/pion_mecha.glb",
		"thumb_path": "res://assets/avatars/av_10.png",
		"scale": 0.94,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "kapten_biru",
		"name": "Kapten Biru",
		"desc": "Pion kapten berkacamata aviator neon & lencana petir.",
		"rarity": "RARE",
		"source": "core",
		"glb_path": "res://assets/pawns/kapten_biru.glb",
		"thumb_path": "res://assets/avatars/av_04.png",
		"scale": 0.88,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "bintang_kuning",
		"name": "Bintang Surya",
		"desc": "Pion keren berkacamata neon & headphone bintang emas.",
		"rarity": "RARE",
		"source": "core",
		"glb_path": "res://assets/pawns/bintang_kuning.glb",
		"thumb_path": "res://assets/avatars/av_05.png",
		"scale": 1.01,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "samurai_api",
		"name": "Samurai Api",
		"desc": "Pion samurai berhelm kabuto tanduk emas & crest dadu.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/samurai_api.glb",
		"thumb_path": "res://assets/avatars/av_12.png",
		"scale": 0.87,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "astronot_ludo",
		"name": "Astronot Ludo",
		"desc": "Pion penjelajah angkasa berhelm antariksa & dadu mengorbit.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/astronot_ludo.glb",
		"thumb_path": "res://assets/avatars/av_18.png",
		"scale": 1.02,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "kitsune_cyber",
		"name": "Kitsune Cyber",
		"desc": "Pion rubah futuristik bertelinga neon magenta berkilau.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/kitsune_cyber.glb",
		"thumb_path": "res://assets/avatars/av_27.png",
		"scale": 0.90,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "panda_cyber",
		"name": "Panda Cyber",
		"desc": "Pion panda imut bertelinga bulat & headset esports cyan.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/panda_cyber.glb",
		"thumb_path": "res://assets/avatars/av_40.png",
		"scale": 1.02,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "naga_kosmik",
		"name": "Naga Kosmik",
		"desc": "Pion ksatria naga bertanduk emas & zirah kosmik.",
		"rarity": "LEGEND",
		"source": "core",
		"glb_path": "res://assets/pawns/naga_kosmik.glb",
		"thumb_path": "res://assets/avatars/av_43.png",
		"scale": 0.92,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "malaikat_langit",
		"name": "Malaikat Langit",
		"desc": "Pion penjaga langit ber-halo emas & sayap mutiara.",
		"rarity": "LEGEND",
		"source": "core",
		"glb_path": "res://assets/pawns/malaikat_langit.glb",
		"thumb_path": "res://assets/avatars/av_48.png",
		"scale": 0.91,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "karakter",
		"name": "Penjaga Candi",
		"desc": "Pion chibi bermahkota candi emas, selempang, dan lentera dadu.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/karakter.glb",
		"thumb_path": "res://assets/avatars/av_07.png",
		"scale": 1.08,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "ondel_mini",
		"name": "Ondel Mini",
		"desc": "Pion kepala besar bertopi bunga, gaya ondel-ondel.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/ondel_mini.glb",
		"thumb_path": "res://assets/avatars/av_16.png",
		"scale": 1.11,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "topeng_panji",
		"name": "Topeng Panji",
		"desc": "Pion topeng ramping bermahkota tinggi dan kipas emas.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/topeng_panji.glb",
		"thumb_path": "res://assets/avatars/av_21.png",
		"scale": 0.97,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "wasit_dadu",
		"name": "Wasit Dadu",
		"desc": "Pion wasit berkostum belang, peluit, dan bendera.",
		"rarity": "RARE",
		"source": "core",
		"glb_path": "res://assets/pawns/wasit_dadu.glb",
		"thumb_path": "res://assets/avatars/av_28.png",
		"scale": 1.18,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "penari_payung",
		"name": "Penari Payung",
		"desc": "Pion penari dengan payung emas di atas kepala.",
		"rarity": "RARE",
		"source": "core",
		"glb_path": "res://assets/pawns/penari_payung.glb",
		"thumb_path": "res://assets/avatars/av_33.png",
		"scale": 1.07,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "dwarapala",
		"name": "Dwarapala",
		"desc": "Pion penjaga candi berperut bidang, kumis, dan gada.",
		"rarity": "LEGEND",
		"source": "core",
		"glb_path": "res://assets/pawns/dwarapala.glb",
		"thumb_path": "res://assets/avatars/av_36.png",
		"scale": 1.31,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "enggang",
		"name": "Burung Enggang",
		"desc": "Pion berhias paruh enggang, bulu, dan casque emas.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/enggang.glb",
		"thumb_path": "res://assets/avatars/av_39.png",
		"scale": 1.24,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "semar",
		"name": "Semar",
		"desc": "Pion punakawan berperut bundar, blangkon, dan senyum lebar.",
		"rarity": "RARE",
		"source": "core",
		"glb_path": "res://assets/pawns/semar.glb",
		"thumb_path": "res://assets/avatars/av_44.png",
		"scale": 1.67,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "rahwana",
		"name": "Rahwana",
		"desc": "Pion raja dengan mahkota sepuluh kepala dan taring.",
		"rarity": "LEGEND",
		"source": "core",
		"glb_path": "res://assets/pawns/rahwana.glb",
		"thumb_path": "res://assets/avatars/av_45.png",
		"scale": 1.19,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "shinta",
		"name": "Shinta",
		"desc": "Pion ramping bersanggul emas dan selempang.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/shinta.glb",
		"thumb_path": "res://assets/avatars/av_46.png",
		"scale": 1.40,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "rama",
		"name": "Rama",
		"desc": "Pion pangeran bermahkota dengan busur di tangan.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/rama.glb",
		"thumb_path": "res://assets/avatars/av_47.png",
		"scale": 1.22,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "hanoman",
		"name": "Hanoman",
		"desc": "Pion putih bertelinga, moncong, dan ekor melingkar.",
		"rarity": "LEGEND",
		"source": "core",
		"glb_path": "res://assets/pawns/hanoman.glb",
		"thumb_path": "res://assets/avatars/av_49.png",
		"scale": 1.41,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "laksmana",
		"name": "Laksmana",
		"desc": "Pion pangeran bertombak emas dan mahkota kecil.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/laksmana.glb",
		"thumb_path": "res://assets/avatars/av_22.png",
		"scale": 1.01,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "kumbakarna",
		"name": "Kumbakarna",
		"desc": "Pion raksasa berperut besar, taring, dan gada.",
		"rarity": "LEGEND",
		"source": "core",
		"glb_path": "res://assets/pawns/kumbakarna.glb",
		"thumb_path": "res://assets/avatars/av_24.png",
		"scale": 1.08,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "sugriwa",
		"name": "Sugriwa",
		"desc": "Pion kera bermahkota, dada emas, ekor ke kiri.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/sugriwa.glb",
		"thumb_path": "res://assets/avatars/av_50.png",
		"scale": 1.24,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "mak_lampir",
		"name": "Mak Lampir",
		"desc": "Pion nenek sihir berambut putih, tongkat hijau, dan lesung.",
		"rarity": "LEGEND",
		"source": "core",
		"glb_path": "res://assets/pawns/mak_lampir.glb",
		"thumb_path": "res://assets/avatars/av_19.png",
		"scale": 1.29,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "garuda_emas",
		"name": "Garuda Emas",
		"desc": "Ksatria Garuda Nusantara bermahkota emas dengan sayap berlapis dan inti dada bercahaya.",
		"rarity": "LEGEND",
		"source": "core",
		"glb_path": "res://assets/pawns/garuda_emas.glb",
		"thumb_path": "res://assets/avatars/av_11.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "gatotkaca_cyber",
		"name": "Gatotkaca Cyber",
		"desc": "Gatotkaca futuristik berhelm sayap emas, bintang dada neon, jubah armor, dan bilah energi.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/gatotkaca_cyber.glb",
		"thumb_path": "res://assets/avatars/av_12.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "barong_neon",
		"name": "Barong Neon",
		"desc": "Penjaga Barong Bali bertanduk emas, surai berlapis, dan permata dahi bercahaya.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/barong_neon.glb",
		"thumb_path": "res://assets/avatars/av_13.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "ratu_mahkota",
		"name": "Ratu Mahkota",
		"desc": "Ratu kerajaan 3D Ludo bergaun elegan, mahkota tiga puncak, dan tongkat kristal bercahaya.",
		"rarity": "RARE",
		"source": "core",
		"glb_path": "res://assets/pawns/ratu_mahkota.glb",
		"thumb_path": "res://assets/avatars/av_14.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "buddy_barong",
		"name": "Buddy Barong",
		"desc": "Buddy chibi bertopeng Barong Bali gemoy dengan surai berlapis, taring mungil, dan tanduk emas.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/buddy_barong.glb",
		"thumb_path": "res://assets/avatars/av_15.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "buddy_celengan",
		"name": "Buddy Celengan",
		"desc": "Buddy celengan gemoy berkuping lucu dengan moncong pink dan koin emas menyembul di kepala.",
		"rarity": "RARE",
		"source": "core",
		"glb_path": "res://assets/pawns/buddy_celengan.glb",
		"thumb_path": "res://assets/avatars/av_16.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "buddy_salju",
		"name": "Buddy Salju",
		"desc": "Buddy manusia salju imut dengan syal warna tim, hidung wortel, tangan ranting, dan topi sulap.",
		"rarity": "RARE",
		"source": "core",
		"glb_path": "res://assets/pawns/buddy_salju.glb",
		"thumb_path": "res://assets/avatars/av_17.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "arjuna_panah",
		"name": "Arjuna Panah",
		"desc": "Pemanah legendaris Nusantara bergelung emas dengan busur energi bercahaya.",
		"rarity": "LEGEND",
		"source": "core",
		"glb_path": "res://assets/pawns/arjuna_panah.glb",
		"thumb_path": "res://assets/avatars/av_15.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "bima_gada",
		"name": "Bima Gada",
		"desc": "Ksatria gagah bermahkota sabit emas dengan gada raksasa pemecah arena.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/bima_gada.glb",
		"thumb_path": "res://assets/avatars/av_16.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "patih_gajah",
		"name": "Patih Gajah",
		"desc": "Panglima Nusantara bermahkota Majapahit, perisai bundar, dan keris emas.",
		"rarity": "LEGEND",
		"source": "core",
		"glb_path": "res://assets/pawns/patih_gajah.glb",
		"thumb_path": "res://assets/avatars/av_17.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "rangda_api",
		"name": "Rangda Api",
		"desc": "Sosok mistis bermahkota nyala lava dengan bola api melayang di tangan.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/rangda_api.glb",
		"thumb_path": "res://assets/avatars/av_18.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "reog_singa",
		"name": "Reog Singa",
		"desc": "Penjaga Reog Nusantara bermahkota kipas merak emas megah bercahaya.",
		"rarity": "LEGEND",
		"source": "core",
		"glb_path": "res://assets/pawns/reog_singa.glb",
		"thumb_path": "res://assets/avatars/av_19.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "cyber_dj",
		"name": "Cyber DJ",
		"desc": "Musisi futuristik ber-headphone neon ganda dan visor cyan bercahaya.",
		"rarity": "RARE",
		"source": "core",
		"glb_path": "res://assets/pawns/cyber_dj.glb",
		"thumb_path": "res://assets/avatars/av_20.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "valkyrie_neon",
		"name": "Valkyrie Neon",
		"desc": "Ksatria langit bersayap kristal cyan dengan tombak cahaya panjang.",
		"rarity": "LEGEND",
		"source": "core",
		"glb_path": "res://assets/pawns/valkyrie_neon.glb",
		"thumb_path": "res://assets/avatars/av_22.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "time_mage",
		"name": "Penjaga Waktu",
		"desc": "Penyihir ruang-waktu berhalo jam emas dan tongkat jam pasir bercahaya.",
		"rarity": "LEGEND",
		"source": "core",
		"glb_path": "res://assets/pawns/time_mage.glb",
		"thumb_path": "res://assets/avatars/av_24.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "frost_king",
		"name": "Raja Es",
		"desc": "Penguasa salju bermahkota kristal es lima puncak dan tongkat beku.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/frost_king.glb",
		"thumb_path": "res://assets/avatars/av_25.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "pirate_gold",
		"name": "Kapten Bajak",
		"desc": "Kapten bajak laut bertopi tricorn emas dan pedang lengkung tajam.",
		"rarity": "RARE",
		"source": "core",
		"glb_path": "res://assets/pawns/pirate_gold.glb",
		"thumb_path": "res://assets/avatars/av_27.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "kucing_hoki",
		"name": "Kucing Hoki",
		"desc": "Kucing keberuntungan berlonceng emas pembawa koin hoki bercahaya.",
		"rarity": "RARE",
		"source": "core",
		"glb_path": "res://assets/pawns/kucing_hoki.glb",
		"thumb_path": "res://assets/avatars/av_28.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "komodo_ksatria",
		"name": "Komodo Ksatria",
		"desc": "Ksatria komodo Nusantara bersisik punggung neon dengan tombak emas.",
		"rarity": "EPIC",
		"source": "core",
		"glb_path": "res://assets/pawns/komodo_ksatria.glb",
		"thumb_path": "res://assets/avatars/av_29.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
	{
		"id": "naga_barongsai",
		"name": "Singa Barongsai",
		"desc": "Barongsai meriah berbulu mutiara, tanduk emas, dan permata dahi neon.",
		"rarity": "LEGEND",
		"source": "core",
		"glb_path": "res://assets/pawns/naga_barongsai.glb",
		"thumb_path": "res://assets/avatars/av_30.png",
		"scale": 1.00,
		"rot_y": 0.0,
		"is_buddy": false,
	},
]

static var _packed_cache: Dictionary = {}   # path -> PackedScene
static var _thumb_cache: Dictionary = {}    # path -> Texture2D

static func _get_dlc_manager() -> Node:
	var ml: MainLoop = Engine.get_main_loop()
	if ml is SceneTree:
		return (ml as SceneTree).root.get_node_or_null("DlcManager")
	return null

static func all_pawns() -> Array:
	var out: Array = []
	var seen: Dictionary = {}
	for c in CORE_PAWNS:
		var d: Dictionary = (c as Dictionary).duplicate(true)
		d["installed"] = true
		d["unlock_type"] = "free"
		d["unlock_cost"] = 0
		d["unlock_hint"] = ""
		out.append(d)
		seen[String(d["id"])] = true

	var dlc: Node = _get_dlc_manager()
	if dlc != null:
		var catalog: Array = dlc.get_packages() if dlc.has_method("get_packages") else []
		for item in catalog:
			if not (item is Dictionary):
				continue
			var pk: Dictionary = item as Dictionary
			if String(pk.get("kind", "")).strip_edges().to_lower() != "pawn":
				continue
			var pid: String = String(pk.get("id", "")).strip_edges()
			if pid == "" or seen.has(pid):
				continue
			var inst_path: String = dlc.get_installed_path(pid) if dlc.has_method("get_installed_path") else ""
			var is_inst: bool = (inst_path != "" and FileAccess.file_exists(inst_path))
			var th_path: String = dlc.get_thumb_path(pid) if dlc.has_method("get_thumb_path") else ""
			var utype: String = String(pk.get("unlock_type", "free")).strip_edges().to_lower()
			var ucost: int = int(pk.get("unlock_cost", 0))
			var rar: String = "LEGEND" if utype == "rank" else ("EPIC" if ucost > 0 else "RARE")
			out.append({
				"id": pid,
				"name": String(pk.get("title", pk.get("name", pid))),
				"desc": String(pk.get("description", "Skin Pion 3D Global DLC.")),
				"rarity": rar,
				"source": "dlc",
				"glb_path": inst_path,
				"thumb_path": th_path,
				"scale": 0.96,
				"rot_y": 0.0,
				"is_buddy": false,
				"installed": is_inst,
				"unlock_type": utype,
				"unlock_cost": ucost,
				"unlock_hint": String(pk.get("unlock_hint", "")),
				"dlc_pkg": pk,
			})
			seen[pid] = true
	return out

static func find_pawn(pawn_id: String) -> Dictionary:
	var target: String = pawn_id.strip_edges()
	for p in all_pawns():
		if String((p as Dictionary).get("id", "")) == target:
			return p as Dictionary
	return CORE_PAWNS[0]

static func load_thumb(info: Dictionary) -> Texture2D:
	var tp: String = String(info.get("thumb_path", "")).strip_edges()
	if tp == "":
		return null
	if _thumb_cache.has(tp):
		return _thumb_cache[tp]
	if tp.begins_with("res://") and ResourceLoader.exists(tp):
		var t := load(tp) as Texture2D
		if t != null:
			_thumb_cache[tp] = t
			return t
	elif FileAccess.file_exists(tp):
		var img := Image.new()
		if img.load(tp) == OK:
			var it := ImageTexture.create_from_image(img)
			_thumb_cache[tp] = it
			return it
	return null

static func _load_glb_scene_node(glb_path: String) -> Node3D:
	if glb_path == "":
		return null
	if glb_path.begins_with("res://"):
		if not _packed_cache.has(glb_path):
			if ResourceLoader.exists(glb_path):
				var ps := load(glb_path) as PackedScene
				if ps != null:
					_packed_cache[glb_path] = ps
		if _packed_cache.has(glb_path):
			var inst: Node = (_packed_cache[glb_path] as PackedScene).instantiate()
			if inst is Node3D:
				return inst as Node3D
		return null

	# Runtime Global DLC .glb via GLTFDocument (cached as PackedScene)
	if not _packed_cache.has(glb_path):
		if not FileAccess.file_exists(glb_path):
			return null
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var abs_path: String = ProjectSettings.globalize_path(glb_path)
		var err: int = doc.append_from_file(abs_path, state)
		if err != OK:
			push_error("PawnCatalog: gagal parse GLB %s (err=%d)" % [glb_path, err])
			return null
		var scene_root: Node = doc.generate_scene(state)
		if scene_root == null:
			return null
		var packed := PackedScene.new()
		_set_owner_recursive(scene_root, scene_root)
		if packed.pack(scene_root) == OK:
			_packed_cache[glb_path] = packed
			scene_root.queue_free()
		elif scene_root is Node3D:
			return scene_root as Node3D
		else:
			scene_root.queue_free()
			return null

	if _packed_cache.has(glb_path):
		var inst2: Node = (_packed_cache[glb_path] as PackedScene).instantiate()
		if inst2 is Node3D:
			return inst2 as Node3D
	return null

static func _set_owner_recursive(node: Node, owner_node: Node) -> void:
	for ch in node.get_children():
		ch.owner = owner_node
		_set_owner_recursive(ch, owner_node)

static func apply_team_color_to_pawn(root_node: Node, team_col: Color) -> bool:
	var pawn_tcol: Color = team_col.lightened(0.26) if team_col.get_luminance() < 0.30 else team_col.lightened(0.08)
	var pawn_pcol: Color = pawn_tcol.darkened(0.14)
	var pawn_gcol: Color = pawn_tcol.lightened(0.42)
	var found_team_slot: bool = false
	var stack: Array = [root_node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back() as Node
		for ch in cur.get_children():
			stack.append(ch)
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh == null:
				continue
			for si in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.get_active_material(si)
				if mat == null:
					continue
				var mname: String = mat.resource_name.to_lower()
				if mname == "teamprimary" or mname == "team_primary":
					var nm := (mat.duplicate() as StandardMaterial3D) if mat is StandardMaterial3D else StandardMaterial3D.new()
					nm.albedo_color = pawn_tcol
					mi.set_surface_override_material(si, nm)
					found_team_slot = true
				elif mname == "teamaccent" or mname == "team_accent":
					var nm2 := (mat.duplicate() as StandardMaterial3D) if mat is StandardMaterial3D else StandardMaterial3D.new()
					nm2.albedo_color = pawn_pcol
					mi.set_surface_override_material(si, nm2)
					found_team_slot = true
				elif mname == "teamglow" or mname == "team_glow":
					var nm3 := (mat.duplicate() as StandardMaterial3D) if mat is StandardMaterial3D else StandardMaterial3D.new()
					nm3.albedo_color = pawn_gcol
					nm3.emission_enabled = true
					nm3.emission = pawn_gcol
					nm3.emission_energy_multiplier = 1.4
					mi.set_surface_override_material(si, nm3)
					found_team_slot = true
	return found_team_slot

static func instantiate_pawn(pawn_id: String, team_col: Color) -> Dictionary:
	var info: Dictionary = find_pawn(pawn_id)
	var glb_path: String = String(info.get("glb_path", ""))
	var is_buddy: bool = bool(info.get("is_buddy", false))
	var node: Node3D = _load_glb_scene_node(glb_path)
	if node == null:
		info = CORE_PAWNS[0]
		is_buddy = true
		node = _load_glb_scene_node(String(info["glb_path"]))
	if node != null:
		var sc: float = float(info.get("scale", 0.96))
		node.scale = Vector3(sc, sc, sc)
		node.rotation.y = float(info.get("rot_y", 0.0))
		if not is_buddy:
			apply_team_color_to_pawn(node, team_col)
	return {"node": node, "is_buddy": is_buddy, "info": info}

static func pick_ai_pawn_id(seed_idx: int, exclude_id: String = "") -> String:
	var pool: Array = []
	for p in all_pawns():
		var d: Dictionary = p as Dictionary
		if bool(d.get("installed", false)):
			var pid: String = String(d.get("id", ""))
			if pid != "" and pid != exclude_id:
				pool.append(pid)
	if pool.is_empty():
		return DEFAULT_PAWN_ID
	return String(pool[absi(seed_idx) % pool.size()])
