extends Control
# WorkshopPage.gd — Standalone Shop & Wardrobe untuk 3D Ludo (id.nufat.ludo3d).
# Menampilkan kosmetik Buddy (Topi, Finishing, Trail, Selebrasi) serta paket DLC Ludo (Papan, Dadu, Bendera).

const UiTheme = preload("res://scripts/UiTheme.gd")
const LobbyKit = preload("res://scripts/LobbyKit.gd")
const BuddyCosmetics = preload("res://scripts/BuddyCosmetics.gd")
const LudoCatalog = preload("res://modes/ludo/LudoCatalog.gd")
const PlayerWallet = preload("res://scripts/PlayerWallet.gd")
const PlayerProfile = preload("res://scripts/PlayerProfile.gd")

const ACCENT: Color = Color(0.20, 0.92, 0.72)
const GOLD: Color = Color(1.0, 0.82, 0.20)

signal back_requested
signal pawn_gallery_requested

var _active_cat: String = "all" # "all" | "ludo_dlc" | "cosmetics"
var _page_idx: int = 0
const PER_PAGE: int = 6

var _grid: GridContainer = null
var _status_lbl: Label = null
var _vp_lbl: Label = null
var _page_lbl: Label = null
var _cat_btns: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_refresh_wallet()
	_rebuild_grid()

	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc != null:
		if rc.has_signal("item_purchased") and not rc.item_purchased.is_connected(_on_item_purchased):
			rc.item_purchased.connect(_on_item_purchased)
		if rc.has_signal("cosmetics_changed") and not rc.cosmetics_changed.is_connected(_on_cosmetics_changed):
			rc.cosmetics_changed.connect(_on_cosmetics_changed)
		if rc.has_signal("profile_synced") and not rc.profile_synced.is_connected(_on_profile_synced):
			rc.profile_synced.connect(_on_profile_synced)

	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and dlc.has_signal("dlc_updated") and not dlc.dlc_updated.is_connected(_on_dlc_updated):
		dlc.dlc_updated.connect(_on_dlc_updated)

func _on_item_purchased(ok: bool, item_id: String, msg: String) -> void:
	if _status_lbl != null:
		_status_lbl.text = msg if msg != "" else (("Berhasil membuka %s!" % item_id) if ok else ("Gagal membuka %s" % item_id))
	_refresh_wallet()
	_rebuild_grid()

func _on_cosmetics_changed(_loadout: Dictionary) -> void:
	_rebuild_grid()

func _on_profile_synced(_ok: bool, _player: Dictionary) -> void:
	_refresh_wallet()
	_rebuild_grid()

func _on_dlc_updated() -> void:
	_rebuild_grid()

func _refresh_wallet() -> void:
	var vp: int = 0
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc != null:
		vp = int(rc.get("vp_total"))
	if vp <= 0:
		vp = PlayerWallet.coins()
	if _vp_lbl != null:
		_vp_lbl.text = "VP %d" % vp

func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/ludo/bg_sky_island.jpg"):
		bg.texture = load("res://assets/ludo/bg_sky_island.jpg") as Texture2D
	add_child(bg)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.03, 0.05, 0.12, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var root_v := VBoxContainer.new()
	root_v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_v.add_theme_constant_override("margin_left", 20)
	root_v.add_theme_constant_override("margin_right", 20)
	root_v.add_theme_constant_override("margin_top", 12)
	root_v.add_theme_constant_override("margin_bottom", 12)
	root_v.add_theme_constant_override("separation", 10)
	add_child(root_v)

	_vp_lbl = LobbyKit.pill("VP 0", GOLD, Color(0.12, 0.08, 0.02))
	var head := LobbyKit.sub_header("ludo", "SHOP · 3D LUDO", 26, [_vp_lbl], func(): back_requested.emit())
	root_v.add_child(head)

	var top_ctl := HBoxContainer.new()
	top_ctl.add_theme_constant_override("separation", 8)
	root_v.add_child(top_ctl)

	for spec in [["all", "SEMUA"], ["ludo_dlc", "MAP & DADU DLC"], ["cosmetics", "KOSMETIK BUDDY"]]:
		var cid: String = String(spec[0])
		var b := Button.new()
		b.text = String(spec[1])
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(148, 40)
		b.pressed.connect(func():
			_active_cat = cid
			_page_idx = 0
			_refresh_tabs()
			_rebuild_grid()
		)
		top_ctl.add_child(b)
		_cat_btns[cid] = b
	_refresh_tabs()

	var pawn_btn := Button.new()
	pawn_btn.text = "GALERI PION 3D"
	pawn_btn.focus_mode = Control.FOCUS_NONE
	pawn_btn.custom_minimum_size = Vector2(158, 40)
	LobbyKit.style_segment(pawn_btn, true, GOLD)
	pawn_btn.pressed.connect(func(): pawn_gallery_requested.emit())
	top_ctl.add_child(pawn_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_ctl.add_child(sp)

	var prev_p := LobbyKit.nav_btn("◀", Vector2(40, 40))
	prev_p.pressed.connect(func(): _step_page(-1))
	top_ctl.add_child(prev_p)

	_page_lbl = UiTheme.label("1 / 1", 14, GOLD, 3)
	top_ctl.add_child(_page_lbl)

	var next_p := LobbyKit.nav_btn("▶", Vector2(40, 40))
	next_p.pressed.connect(func(): _step_page(1))
	top_ctl.add_child(next_p)

	var panel := LobbyKit.hud_panel("KATALOG ITEM & DLC", ACCENT)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_child(panel)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	panel.body.add_child(_grid)

	_status_lbl = UiTheme.label("Pilih item atau paket DLC untuk dibuka / dipakai.", 13, Color(0.82, 0.94, 1.0), 3)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_v.add_child(_status_lbl)

func _refresh_tabs() -> void:
	for k in _cat_btns.keys():
		LobbyKit.style_segment(_cat_btns[k] as Button, String(k) == _active_cat, ACCENT)

func _step_page(dir: int) -> void:
	var items: Array = _collect_items()
	var total_pages: int = maxi(1, ceili(float(items.size()) / float(PER_PAGE)))
	_page_idx = (_page_idx + dir + total_pages) % total_pages
	_rebuild_grid()

func _collect_items() -> Array:
	var out: Array = []
	var rc: Node = get_node_or_null("/root/RankingClient")
	var owned: Array = BuddyCosmetics.default_owned()
	var eq: Dictionary = {}
	if rc != null:
		if rc.has_method("get_equipped_cosmetics"):
			eq = rc.call("get_equipped_cosmetics") as Dictionary
		var rc_owned: Variant = rc.get("owned_cosmetics")
		if rc_owned is Array:
			for oid in (rc_owned as Array):
				if not owned.has(oid):
					owned.append(oid)

	if _active_cat == "all" or _active_cat == "ludo_dlc":
		for bid_v in LudoCatalog.list_board_ids():
			var bid: String = String(bid_v)
			var li: Dictionary = LudoCatalog.get_lock_info(bid)
			var unl: bool = bool(li.get("unlocked", true))
			out.append({
				"id": "board_" + bid,
				"raw_id": bid,
				"kind": "board",
				"buy_id": String(li.get("buy_id", bid)),
				"cat": "ludo_dlc",
				"title": LudoCatalog.get_board_title(bid),
				"sub": LudoCatalog.get_board_subtitle(bid),
				"badge": "MAP DLC" if LudoCatalog.is_dlc_board(bid) else "MAP",
				"unlocked": unl,
				"equipped": false,
				"can_equip": false,
				"can_buy": (not unl) and bool(li.get("can_buy", false)),
				"cost_vp": int(li.get("cost_vp", 0)),
				"hint": String(li.get("hint", "Terkunci")),
				"accent": GOLD,
			})

		for did_v in LudoCatalog.list_dice_ids():
			var did: String = String(did_v)
			var dli: Dictionary = LudoCatalog.get_dice_lock_info(did)
			var dunl: bool = bool(dli.get("unlocked", true))
			out.append({
				"id": "dice_" + did,
				"raw_id": did,
				"kind": "dice",
				"buy_id": String(dli.get("buy_id", did)),
				"cat": "ludo_dlc",
				"title": "Dadu: " + LudoCatalog.get_dice_title(did),
				"sub": "Skin & tekstur dadu 3D",
				"badge": "DADU DLC" if LudoCatalog.is_dlc_dice(did) else "DADU",
				"slot": "dice",
				"unlocked": dunl,
				"equipped": dunl and (did == PlayerProfile.dice_id()),
				"can_equip": dunl and (did != PlayerProfile.dice_id()),
				"can_buy": (not dunl) and bool(dli.get("can_buy", false)),
				"cost_vp": int(dli.get("cost_vp", 0)),
				"min_rp": int(dli.get("min_rp", 0)),
				"unlock_type": String(dli.get("unlock_type", "free")),
				"hint": String(dli.get("hint", "Terkunci")),
				"accent": Color(0.80, 0.56, 1.0),
			})

		for fid_v in LudoCatalog.list_flag_ids():
			var fid: String = String(fid_v)
			var fli: Dictionary = LudoCatalog.get_flag_lock_info(fid)
			var funl: bool = bool(fli.get("unlocked", true))
			out.append({
				"id": "flag_" + fid,
				"raw_id": fid,
				"kind": "flag",
				"buy_id": String(fli.get("buy_id", fid)),
				"cat": "ludo_dlc",
				"title": "Bendera: " + LudoCatalog.get_flag_title(fid),
				"sub": "Bendera markas tim 3D",
				"badge": "BENDERA DLC" if LudoCatalog.is_dlc_flag(fid) else "BENDERA",
				"unlocked": funl,
				"equipped": false,
				"can_equip": false,
				"can_buy": (not funl) and bool(fli.get("can_buy", false)),
				"cost_vp": int(fli.get("cost_vp", 0)),
				"hint": String(fli.get("hint", "Terkunci")),
				"accent": Color(1.0, 0.56, 0.30),
			})

	if _active_cat == "all" or _active_cat == "cosmetics":
		for sl in ["hat", "finish", "trail", "celeb"]:
			for item_v in BuddyCosmetics.items_for_slot(sl):
				if not (item_v is Dictionary):
					continue
				var it: Dictionary = item_v as Dictionary
				var iid: String = String(it.get("id", ""))
				var cost: int = int(it.get("cost_vp", 0))
				var is_own: bool = (cost <= 0) or owned.has(iid)
				var is_eq: bool = String(eq.get(sl, "")) == iid
				out.append({
					"id": iid,
					"buy_id": iid,
					"slot": sl,
					"raw_id": iid,
					"kind": "cosmetic",
					"cat": "cosmetics",
					"title": String(it.get("name", iid)),
					"sub": String(it.get("desc", "Kosmetik pion Buddy")),
					"badge": sl.to_upper(),
					"unlocked": is_own,
					"equipped": is_eq,
					"can_equip": is_own and not is_eq,
					"can_buy": (not is_own) and cost > 0,
					"cost_vp": cost,
					"hint": "Butuh %d VP" % cost,
					"accent": ACCENT,
				})

	return out

func _rebuild_grid() -> void:
	if _grid == null:
		return
	for ch in _grid.get_children():
		ch.queue_free()

	var items: Array = _collect_items()
	var total_pages: int = maxi(1, ceili(float(items.size()) / float(PER_PAGE)))
	_page_idx = clampi(_page_idx, 0, total_pages - 1)
	if _page_lbl != null:
		_page_lbl.text = "%d / %d" % [_page_idx + 1, total_pages]

	var start_i: int = _page_idx * PER_PAGE
	var end_i: int = mini(items.size(), start_i + PER_PAGE)
	for i in range(start_i, end_i):
		_grid.add_child(_make_card(items[i] as Dictionary))

func _resolve_card_texture(it: Dictionary) -> Texture2D:
	var kind: String = String(it.get("kind", ""))
	var raw_id: String = String(it.get("raw_id", it.get("id", "")))
	if kind == "board":
		var bt: Texture2D = LudoCatalog.get_thumb_texture(raw_id)
		if bt != null:
			return bt
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and raw_id != "":
		if dlc.has_method("get_thumb_texture"):
			var dt: Texture2D = dlc.call("get_thumb_texture", raw_id) as Texture2D
			if dt != null:
				return dt
		if dlc.has_method("get_thumb_path"):
			var tp: String = String(dlc.call("get_thumb_path", raw_id))
			if tp != "" and FileAccess.file_exists(tp):
				var img := Image.new()
				if img.load(tp) == OK:
					return ImageTexture.create_from_image(img)
	if kind == "dice":
		var dct: Texture2D = LudoCatalog.get_dice_thumb_texture(raw_id)
		if dct != null:
			return dct
		var d_pool: Array = ["av_01", "av_06", "av_14", "av_18", "av_23", "av_33"]
		var dp: String = "res://assets/avatars/%s.png" % String(d_pool[absi(raw_id.hash()) % d_pool.size()])
		if ResourceLoader.exists(dp):
			return load(dp) as Texture2D
	elif kind == "flag":
		var f_pool: Array = ["av_02", "av_12", "av_30", "av_32", "av_41", "av_50"]
		var fp: String = "res://assets/avatars/%s.png" % String(f_pool[absi(raw_id.hash()) % f_pool.size()])
		if ResourceLoader.exists(fp):
			return load(fp) as Texture2D
	var av_num: int = (absi(raw_id.hash()) % 50) + 1
	var ap: String = "res://assets/avatars/av_%02d.png" % av_num
	if ResourceLoader.exists(ap):
		return load(ap) as Texture2D
	return null

func _make_card_vignette() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.38, 0.72, 1.0])
	g.colors = PackedColorArray([
		Color(0.02, 0.05, 0.14, 0.42),
		Color(0.02, 0.05, 0.14, 0.18),
		Color(0.02, 0.06, 0.16, 0.80),
		Color(0.02, 0.05, 0.14, 0.96),
	])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_LINEAR
	gt.fill_from = Vector2(0.5, 0.0)
	gt.fill_to = Vector2(0.5, 1.0)
	gt.width = 16
	gt.height = 128
	return gt

func _make_card(it: Dictionary) -> Control:
	var acc: Color = it.get("accent", ACCENT) as Color
	var is_unl: bool = bool(it.get("unlocked", false))
	var is_eq: bool = bool(it.get("equipped", false))

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.04, 0.09, 0.22, 0.96)
	csb.border_color = LobbyKit.GREEN if is_eq else (acc if is_unl else Color(acc.r, acc.g, acc.b, 0.75))
	csb.set_border_width_all(2)
	csb.set_corner_radius_all(16)
	csb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	csb.shadow_size = 8
	csb.shadow_offset = Vector2(0, 3)
	card.add_theme_stylebox_override("panel", csb)

	# Layer 1: Full-bleed artwork poster / karakter 3D
	var art := TextureRect.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = _resolve_card_texture(it)
	if tex != null:
		art.texture = tex
	card.add_child(art)

	# Layer 2: Vignette gradien gelap agar teks & tombol kontras tajam
	var vig := TextureRect.new()
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.texture = _make_card_vignette()
	card.add_child(vig)

	# Layer 3: Konten teks + badge + tombol aksi
	var pad := MarginContainer.new()
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pad.add_theme_constant_override("margin_left", 12)
	pad.add_theme_constant_override("margin_right", 12)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 10)
	card.add_child(pad)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	pad.add_child(vb)

	var top_hb := HBoxContainer.new()
	vb.add_child(top_hb)
	top_hb.add_child(LobbyKit.pill(String(it.get("badge", "ITEM")), acc, Color(0.04, 0.06, 0.14, 0.90)))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(sp)
	var cost_v: int = int(it.get("cost_vp", 0))
	var req_rp: int = int(it.get("min_rp", 0))
	var is_rank_item: bool = (String(it.get("unlock_type", "")) == "rank" and req_rp > 0)
	var price_txt: String = ("RANK %d PTS" % req_rp) if is_rank_item else ("GRATIS" if cost_v <= 0 else "%d VP" % cost_v)
	var price_col: Color = Color(0.84, 0.42, 1.0) if is_rank_item else (LobbyKit.GREEN if cost_v <= 0 else GOLD)
	top_hb.add_child(LobbyKit.pill(price_txt, price_col, Color(0.04, 0.07, 0.16, 0.90)))

	# Ruang tengah agar ilustrasi gambar terlihat jelas
	var mid_sp := Control.new()
	mid_sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(mid_sp)

	var ttl := UiTheme.label(String(it.get("title", "")), 16, Color(1, 1, 1), 4)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	ttl.clip_text = true
	vb.add_child(ttl)

	var sub := UiTheme.label(String(it.get("sub", "")), 11, Color(0.86, 0.93, 1.0), 2)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.max_lines_visible = 2
	sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	vb.add_child(sub)

	var act_btn: Button
	if is_eq:
		act_btn = LobbyKit.hex_btn("✓ TERPAKAI", LobbyKit.GREEN, 13, Vector2(0, 38))
		act_btn.disabled = true
	elif bool(it.get("can_equip", false)):
		act_btn = LobbyKit.hex_btn("PAKAI", ACCENT, 13, Vector2(0, 38))
		var sl: String = String(it.get("slot", "hat"))
		var iid: String = String(it.get("id", ""))
		var raw_eq: String = String(it.get("raw_id", iid))
		var ttl_eq: String = String(it.get("title", raw_eq))
		act_btn.pressed.connect(func():
			if sl == "dice":
				PlayerProfile.set_dice_id(raw_eq)
				if _status_lbl != null:
					_status_lbl.text = "%s dipasang! Dadu 3D ini langsung dipakai saat main." % ttl_eq
			else:
				var rc: Node = get_node_or_null("/root/RankingClient")
				if rc != null and rc.has_method("equip_cosmetic"):
					rc.call("equip_cosmetic", sl, iid)
			_rebuild_grid()
		)
	elif is_unl:
		act_btn = LobbyKit.hex_btn("✓ TERBUKA", LobbyKit.GREEN, 13, Vector2(0, 38))
		act_btn.disabled = true
	elif bool(it.get("can_buy", false)):
		act_btn = LobbyKit.cta("BUKA (%d VP)" % cost_v, GOLD, 40.0, 13)
		var bid_buy: String = String(it.get("buy_id", ""))
		var raw_buy: String = String(it.get("raw_id", ""))
		var req_cost: int = cost_v
		act_btn.pressed.connect(func():
			var rc: Node = get_node_or_null("/root/RankingClient")
			if rc == null:
				return
			if bid_buy.begins_with("dice_") and rc.has_method("spend_vp_for_dice"):
				var r_d: Dictionary = rc.call("spend_vp_for_dice", raw_buy, req_cost) as Dictionary
				if _status_lbl != null:
					_status_lbl.text = String(r_d.get("msg", ""))
			elif bid_buy.begins_with("board_") and rc.has_method("spend_vp_for_board"):
				var r_b: Dictionary = rc.call("spend_vp_for_board", raw_buy, req_cost) as Dictionary
				if _status_lbl != null:
					_status_lbl.text = String(r_b.get("msg", ""))
			elif rc.has_method("buy_cosmetic"):
				rc.call("buy_cosmetic", bid_buy)
		)
	else:
		var h_txt: String = String(it.get("hint", "")).strip_edges()
		act_btn = LobbyKit.hex_btn(h_txt if h_txt != "" else "TERKUNCI", Color(0.42, 0.50, 0.64), 12, Vector2(0, 38))
		act_btn.disabled = true

	act_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(act_btn)
	return card
