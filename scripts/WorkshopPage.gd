extends Control
# WorkshopPage.gd — Shop & Galeri 3D Ludo dengan 5 Tab Besar Ramah Jempol:
# PION 3D (Live 3D .glb Core + Global DLC) | DADU | MAP | BENDERA | KOSMETIK

const UiTheme = preload("res://scripts/UiTheme.gd")
const LobbyKit = preload("res://scripts/LobbyKit.gd")
const ToonKit = preload("res://scripts/ToonKit.gd")
const ToonStyle = preload("res://scripts/ToonStyle.gd")
const EsportsStyle = preload("res://scripts/EsportsStyle.gd")
const BuddyCosmetics = preload("res://scripts/BuddyCosmetics.gd")
const LudoCatalog = preload("res://modes/ludo/LudoCatalog.gd")
const LudoEmoteCatalog = preload("res://modes/ludo/LudoEmoteCatalog.gd")
const PawnCatalog = preload("res://scripts/PawnCatalog.gd")
const PlayerWallet = preload("res://scripts/PlayerWallet.gd")
const PlayerProfile = preload("res://scripts/PlayerProfile.gd")

const ACCENT: Color = Color(0.18, 0.90, 1.0)
const GOLD: Color = Color(1.0, 0.82, 0.20)
const EMERALD: Color = Color(0.16, 0.96, 0.60)
const MAGENTA: Color = Color(0.88, 0.28, 1.0)

signal back_requested
signal pawn_gallery_requested

var _active_cat: String = "pawns" # "pawns" | "dice" | "map" | "flag" | "cosmetics"
var _page_idx: int = 0
const PER_PAGE: int = 6

var _cat_btns: Dictionary = {}
var _vp_lbl: Label = null
var _status_lbl: Label = null
var _voucher_modal: Control = null
var _voucher_input: LineEdit = null
var _voucher_msg_lbl: Label = null
var _voucher_qa_box: HBoxContainer = null
var _voucher_http: HTTPRequest = null
var _voucher_btn: Button = null

# Area Grid Reguler (Dadu / Map / Bendera / Kosmetik)
var _pager_box: HBoxContainer = null
var _page_lbl: Label = null
var _grid_panel: Control = null
var _bgm_bar: HBoxContainer = null
var _bgm_mode_btn: Button = null
var _bgm_next_btn: Button = null
var _bgm_now_lbl: Label = null
var _grid: GridContainer = null

# Area Embedded Galeri Pion 3D (.glb Core + Global DLC)
var _pawn_root: HBoxContainer = null
var _pawn_filter: String = "all" # "all" | "core" | "dlc"
var _pawn_filter_btns: Dictionary = {}
var _pawn_scroll: ScrollContainer = null
var _pawn_grid: GridContainer = null
var _sel_pawn_id: String = ""
var _preview_team_idx: int = 0
var _preview_pivot: Node3D = null
var _preview_pedestal_mat: StandardMaterial3D = null
var _pawn_name_lbl: Label = null
var _pawn_meta_lbl: Label = null
var _pawn_desc_lbl: Label = null
var _pawn_act_btn: Button = null

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sel_pawn_id = PlayerProfile.pawn_id()
	_build_ui()
	_refresh_wallet()
	_switch_category("pawns")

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

func _process(delta: float) -> void:
	if _active_cat == "pawns" and _preview_pivot != null and is_instance_valid(_preview_pivot):
		_preview_pivot.rotation.y += delta * 0.85

func _on_item_purchased(ok: bool, item_id: String, msg: String) -> void:
	if _status_lbl != null:
		_status_lbl.text = msg if msg != "" else (("Berhasil membuka %s!" % item_id) if ok else ("Gagal membuka %s" % item_id))
	_refresh_wallet()
	_refresh_active_view()

func _on_cosmetics_changed(_loadout: Dictionary) -> void:
	_refresh_active_view()

func _on_profile_synced(_ok: bool, _player: Dictionary) -> void:
	_refresh_wallet()
	_refresh_active_view()

func _on_dlc_updated() -> void:
	_refresh_voucher_badge()
	_refresh_active_view()

func _refresh_voucher_badge() -> void:
	if _voucher_btn == null:
		return
	var dlc: Node = get_node_or_null("/root/DlcManager")
	var qa_on: bool = dlc != null and dlc.has_method("is_qa_mode") and bool(dlc.call("is_qa_mode"))
	_voucher_btn.text = "QA ON ✓" if qa_on else "VOUCHER"

func _open_voucher_modal() -> void:
	if _voucher_modal == null:
		_build_voucher_modal()
	if _voucher_input != null:
		_voucher_input.text = ""
	var dlc: Node = get_node_or_null("/root/DlcManager")
	var qa_on: bool = dlc != null and dlc.has_method("is_qa_mode") and bool(dlc.call("is_qa_mode"))
	if _voucher_qa_box != null:
		_voucher_qa_box.visible = qa_on
	if _voucher_msg_lbl != null:
		_voucher_msg_lbl.text = "Mode DLC Preview (QA) sedang AKTIF." if qa_on else "Masukkan kode voucher promo atau kode akses DLC Preview (QA)."
	_voucher_modal.visible = true

func _build_voucher_modal() -> void:
	_voucher_http = HTTPRequest.new()
	_voucher_http.timeout = 15.0
	add_child(_voucher_http)
	_voucher_http.request_completed.connect(_on_voucher_http_done)

	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.06, 0.16, 0.78)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	_voucher_modal = overlay

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(cc)

	var panel := ToonKit.ToonPanel.new("KODE VOUCHER & DLC PREVIEW")
	EsportsStyle.apply_to_toon_panel(panel, EsportsStyle.GOLD)
	panel.custom_minimum_size = Vector2(540, 290)
	cc.add_child(panel)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 12)
	panel.body.add_child(vb)

	_voucher_msg_lbl = UiTheme.label("Masukkan kode voucher promo atau kode akses DLC Preview (QA).", 14, Color(0.90, 0.96, 1.0), 3)
	_voucher_msg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_voucher_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_voucher_msg_lbl)

	_voucher_input = LineEdit.new()
	_voucher_input.placeholder_text = "Ketik kode voucher (mis. PROMO / QA-LUDO-2026)"
	_voucher_input.custom_minimum_size = Vector2(0, 50)
	_voucher_input.add_theme_font_size_override("font_size", 18)
	_voucher_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_voucher_input)

	var act_row := HBoxContainer.new()
	act_row.alignment = BoxContainer.ALIGNMENT_CENTER
	act_row.add_theme_constant_override("separation", 12)
	vb.add_child(act_row)

	var claim_b: Button = ToonKit.btn("KLAIM KODE", "green", 15, Vector2(180, 48))
	claim_b.pressed.connect(_submit_voucher_code)
	act_row.add_child(claim_b)

	var close_b: Button = ToonKit.btn("TUTUP", "blue", 15, Vector2(130, 48))
	close_b.pressed.connect(func():
		if _voucher_modal != null:
			_voucher_modal.visible = false
	)
	act_row.add_child(close_b)

	_voucher_qa_box = HBoxContainer.new()
	_voucher_qa_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_voucher_qa_box.add_theme_constant_override("separation", 10)
	_voucher_qa_box.visible = false
	vb.add_child(_voucher_qa_box)

	var ref_b: Button = ToonKit.btn("REFRESH DLC QA", "gold", 13, Vector2(175, 42))
	ref_b.pressed.connect(func():
		var dlc: Node = get_node_or_null("/root/DlcManager")
		if dlc != null and dlc.has_method("refresh_now"):
			dlc.call("refresh_now")
		if _voucher_msg_lbl != null:
			_voucher_msg_lbl.text = "Menyegarkan katalog DLC Preview (QA)..."
	)
	_voucher_qa_box.add_child(ref_b)

	var exit_qa_b: Button = ToonKit.btn("KELUAR MODE QA", "red", 13, Vector2(175, 42))
	exit_qa_b.pressed.connect(func():
		var dlc: Node = get_node_or_null("/root/DlcManager")
		if dlc != null and dlc.has_method("disable_qa_mode"):
			dlc.call("disable_qa_mode")
		_refresh_voucher_badge()
		if _voucher_qa_box != null:
			_voucher_qa_box.visible = false
		if _voucher_msg_lbl != null:
			_voucher_msg_lbl.text = "Mode QA dimatikan. Kembali ke katalog DLC publik."
	)
	_voucher_qa_box.add_child(exit_qa_b)

func _submit_voucher_code() -> void:
	if _voucher_input == null or _voucher_http == null:
		return
	var code: String = _voucher_input.text.strip_edges()
	if code == "":
		if _voucher_msg_lbl != null:
			_voucher_msg_lbl.text = "Kode voucher belum diisi."
		return
	var up: String = code.to_upper()
	if up == "QA-OFF" or up == "EXIT-QA":
		var dlc: Node = get_node_or_null("/root/DlcManager")
		if dlc != null and dlc.has_method("disable_qa_mode"):
			dlc.call("disable_qa_mode")
		_refresh_voucher_badge()
		if _voucher_qa_box != null:
			_voucher_qa_box.visible = false
		if _voucher_msg_lbl != null:
			_voucher_msg_lbl.text = "Mode QA dimatikan. Kembali ke katalog DLC publik."
		return
	if _voucher_msg_lbl != null:
		_voucher_msg_lbl.text = "Memeriksa kode voucher ke server..."
	_voucher_http.cancel_request()
	var dlc_n: Node = get_node_or_null("/root/DlcManager")
	var base: String = String(dlc_n.get("api_base")) if dlc_n != null else "https://thecuptip.nufat.id"
	var body: String = JSON.stringify({"action": "verify_qa_voucher", "code": code})
	_voucher_http.set_meta("pending_code", code)
	_voucher_http.request(base.rstrip("/") + "/api/dlc", PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, body)

func _on_voucher_http_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		if _voucher_msg_lbl != null:
			_voucher_msg_lbl.text = "Gagal terhubung ke server voucher (periksa internet)."
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary):
		if _voucher_msg_lbl != null:
			_voucher_msg_lbl.text = "Respon server voucher tidak valid."
		return
	var d: Dictionary = parsed as Dictionary
	if bool(d.get("ok", false)) and bool(d.get("qa_preview", false)):
		var used_code: String = String(_voucher_http.get_meta("pending_code", "")).strip_edges()
		var dlc: Node = get_node_or_null("/root/DlcManager")
		if dlc != null and dlc.has_method("enable_qa_mode"):
			dlc.call("enable_qa_mode", used_code)
		_refresh_voucher_badge()
		if _voucher_qa_box != null:
			_voucher_qa_box.visible = true
		if _voucher_msg_lbl != null:
			_voucher_msg_lbl.text = "✅ " + String(d.get("message", "Mode DLC Preview (QA) AKTIF!"))
		if _status_lbl != null:
			_status_lbl.text = "🧪 Mode DLC Preview (QA) AKTIF — DLC status Review dimuat!"
	else:
		if _voucher_msg_lbl != null:
			_voucher_msg_lbl.text = "❌ " + String(d.get("error", "Kode voucher tidak valid atau sudah kedaluwarsa."))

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
	elif ResourceLoader.exists("res://assets/submenu_bg.jpg"):
		bg.texture = load("res://assets/submenu_bg.jpg") as Texture2D
	add_child(bg)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = EsportsStyle.BG_DIM
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var root_v := VBoxContainer.new()
	root_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_v.add_theme_constant_override("separation", 10)
	margin.add_child(root_v)

	var head_panel := PanelContainer.new()
	head_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_panel.add_theme_stylebox_override("panel", EsportsStyle.header_bar_box(EsportsStyle.CYAN))
	root_v.add_child(head_panel)

	var head := HBoxContainer.new()
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	head.add_theme_constant_override("separation", 12)
	head_panel.add_child(head)

	var back_b := Button.new()
	back_b.text = "← KEMBALI"
	back_b.custom_minimum_size = Vector2(132, 44)
	EsportsStyle.style_btn(back_b, "dark", 14, 10)
	back_b.pressed.connect(func(): back_requested.emit())
	head.add_child(back_b)

	var title_wrap := CenterContainer.new()
	title_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t_lbl := UiTheme.label("ARMORY · SHOP 3D LUDO", 22, EsportsStyle.TEXT_PRIMARY, 2)
	title_wrap.add_child(t_lbl)
	head.add_child(title_wrap)

	var vp_box := PanelContainer.new()
	vp_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vp_box.add_theme_stylebox_override("panel", EsportsStyle.pill_box(EsportsStyle.GOLD, false, 10))
	_vp_lbl = UiTheme.label("VP 0", 16, EsportsStyle.GOLD, 2)
	vp_box.add_child(_vp_lbl)
	head.add_child(vp_box)

	_voucher_btn = Button.new()
	_voucher_btn.text = "VOUCHER"
	_voucher_btn.custom_minimum_size = Vector2(124, 44)
	EsportsStyle.style_btn(_voucher_btn, "gold", 14, 10)
	_voucher_btn.pressed.connect(_open_voucher_modal)
	head.add_child(_voucher_btn)
	_refresh_voucher_badge()

	# Baris 5 Tab Kategori Besar Ramah Jempol (tinggi 56px, lebar penuh merata)
	var top_ctl := HBoxContainer.new()
	top_ctl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_ctl.add_theme_constant_override("separation", 10)
	root_v.add_child(top_ctl)

	for spec in [
		["pawns", "PION 3D", GOLD],
		["dice", "DADU", Color(0.82, 0.48, 1.0)],
		["map", "MAP", ACCENT],
		["flag", "BENDERA", Color(1.0, 0.56, 0.28)],
		["emotes", "EMOTE", MAGENTA],
		["bgm", "MUSIK", Color(0.46, 0.58, 1.0)],
		["cosmetics", "KOSMETIK", EMERALD],
	]:
		var cid: String = String(spec[0])
		var b := Button.new()
		b.text = String(spec[1])
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 56)
		b.add_theme_font_size_override("font_size", 16)
		b.pressed.connect(func(): _switch_category(cid))
		top_ctl.add_child(b)
		_cat_btns[cid] = {"btn": b, "col": spec[2]}

	# Kontrol halaman besar (56x56) hanya tampil pada tab non-Pion 3D
	_pager_box = HBoxContainer.new()
	_pager_box.add_theme_constant_override("separation", 8)
	top_ctl.add_child(_pager_box)

	var prev_p := Button.new()
	prev_p.text = "◀"
	prev_p.custom_minimum_size = Vector2(46, 46)
	EsportsStyle.style_btn(prev_p, "dark", 16, 8)
	prev_p.pressed.connect(func(): _step_page(-1))
	_pager_box.add_child(prev_p)

	_page_lbl = UiTheme.label("1 / 1", 15, EsportsStyle.GOLD, 2)
	_page_lbl.custom_minimum_size = Vector2(52, 0)
	_page_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pager_box.add_child(_page_lbl)

	var next_p := Button.new()
	next_p.text = "▶"
	next_p.custom_minimum_size = Vector2(46, 46)
	EsportsStyle.style_btn(next_p, "dark", 16, 8)
	next_p.pressed.connect(func(): _step_page(1))
	_pager_box.add_child(next_p)

	# Area konten utama (beralih antara Galeri Pion 3D dan Grid Poster Shop)
	_build_pawn_gallery_view(root_v)
	_build_regular_grid_view(root_v)

	_status_lbl = UiTheme.label("Pilih pion 3D, dadu, map, bendera, musik, atau kosmetik untuk dipasang.", 13, Color(0.84, 0.94, 1.0), 3)
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_v.add_child(_status_lbl)

func _build_regular_grid_view(parent_v: VBoxContainer) -> void:
	var panel := ToonKit.ToonPanel.new("KATALOG KOLEKSI")
	EsportsStyle.apply_to_toon_panel(panel, EsportsStyle.CYAN)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent_v.add_child(panel)
	_grid_panel = panel

	_bgm_bar = HBoxContainer.new()
	_bgm_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bgm_bar.add_theme_constant_override("separation", 10)
	_bgm_bar.visible = false
	panel.body.add_child(_bgm_bar)

	_bgm_mode_btn = Button.new()
	_bgm_mode_btn.text = "MODE: BAWAAN MAP"
	_bgm_mode_btn.custom_minimum_size = Vector2(240, 42)
	EsportsStyle.style_btn(_bgm_mode_btn, "cyan", 13, 10)
	_bgm_mode_btn.pressed.connect(func():
		var sfx_m: Node = get_node_or_null("/root/Sfx")
		if sfx_m == null or not sfx_m.has_method("set_bgm_mode"):
			return
		var cur_m: String = String(sfx_m.call("get_bgm_mode")) if sfx_m.has_method("get_bgm_mode") else "map"
		var next_m: String = "map" if cur_m == "playlist" else "playlist"
		sfx_m.call("set_bgm_mode", next_m)
		if _status_lbl != null:
			_status_lbl.text = "Mode Playlist Saya aktif! Lagu koleksimu akan berputar otomatis saat main." if next_m == "playlist" else "Mode Bawaan Map aktif! Setiap map memutar musik tematiknya masing-masing."
		_rebuild_grid()
	)
	_bgm_bar.add_child(_bgm_mode_btn)

	_bgm_next_btn = Button.new()
	_bgm_next_btn.text = "NEXT LAGU ▶"
	_bgm_next_btn.custom_minimum_size = Vector2(150, 42)
	EsportsStyle.style_btn(_bgm_next_btn, "gold", 13, 10)
	_bgm_next_btn.pressed.connect(func():
		var sfx_n: Node = get_node_or_null("/root/Sfx")
		if sfx_n != null and sfx_n.has_method("play_next_playlist_track"):
			var res_n: Dictionary = sfx_n.call("play_next_playlist_track") as Dictionary
			if _status_lbl != null:
				_status_lbl.text = "Memutar lagu berikutnya: %s" % String(res_n.get("title", "BGM"))
			_rebuild_grid()
	)
	_bgm_bar.add_child(_bgm_next_btn)

	_bgm_now_lbl = UiTheme.label("", 13, EsportsStyle.TEXT_PRIMARY, 2)
	_bgm_now_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bgm_now_lbl.clip_text = true
	_bgm_bar.add_child(_bgm_now_lbl)

	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	panel.body.add_child(_grid)

func _build_pawn_gallery_view(parent_v: VBoxContainer) -> void:
	_pawn_root = HBoxContainer.new()
	_pawn_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pawn_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pawn_root.add_theme_constant_override("separation", 14)
	parent_v.add_child(_pawn_root)

	# KIRI: Live 3D Studio Preview (38%)
	var left_panel := ToonKit.ToonPanel.new("PREVIEW 3D LIVE")
	EsportsStyle.apply_to_toon_panel(left_panel, EsportsStyle.GOLD)
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.38
	_pawn_root.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_theme_constant_override("separation", 8)
	left_panel.body.add_child(lv)

	var vp_frame := PanelContainer.new()
	vp_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vp_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var vpsb := StyleBoxFlat.new()
	vpsb.bg_color = EsportsStyle.SURFACE_DEEP
	vpsb.border_color = Color(EsportsStyle.CYAN.r, EsportsStyle.CYAN.g, EsportsStyle.CYAN.b, 0.55)
	vpsb.set_border_width_all(2)
	vpsb.set_corner_radius_all(12)
	vp_frame.add_theme_stylebox_override("panel", vpsb)
	lv.add_child(vp_frame)

	var svc := SubViewportContainer.new()
	svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	svc.stretch = true
	vp_frame.add_child(svc)

	var svp := SubViewport.new()
	svp.transparent_bg = true
	svp.own_world_3d = true
	svp.msaa_3d = Viewport.MSAA_2X
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svc.add_child(svp)

	var stage := Node3D.new()
	svp.add_child(stage)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 1.15, 2.75)
	cam.fov = 38.0
	stage.add_child(cam)
	cam.look_at(Vector3(0.0, 0.72, 0.0), Vector3.UP)

	var key_l := DirectionalLight3D.new()
	key_l.rotation_degrees = Vector3(-38.0, 32.0, 0.0)
	key_l.light_energy = 1.65
	stage.add_child(key_l)

	var rim_l := DirectionalLight3D.new()
	rim_l.rotation_degrees = Vector3(-18.0, -145.0, 0.0)
	rim_l.light_color = Color(0.45, 0.88, 1.0)
	rim_l.light_energy = 0.95
	stage.add_child(rim_l)

	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.58, 0.68, 0.88)
	env.ambient_light_energy = 0.95
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)

	var ped := MeshInstance3D.new()
	var pcm := CylinderMesh.new()
	pcm.top_radius = 0.64
	pcm.bottom_radius = 0.72
	pcm.height = 0.10
	ped.mesh = pcm
	ped.position = Vector3(0.0, -0.05, 0.0)
	_preview_pedestal_mat = StandardMaterial3D.new()
	_preview_pedestal_mat.albedo_color = Color(0.08, 0.18, 0.36)
	_preview_pedestal_mat.metallic = 0.55
	_preview_pedestal_mat.roughness = 0.25
	_preview_pedestal_mat.emission_enabled = true
	_preview_pedestal_mat.emission = Color(0.18, 0.75, 1.0)
	_preview_pedestal_mat.emission_energy_multiplier = 0.55
	ped.material_override = _preview_pedestal_mat
	stage.add_child(ped)

	_preview_pivot = Node3D.new()
	stage.add_child(_preview_pivot)

	# Tombol uji 4 warna tim (40x34 ramah jempol)
	var col_row := HBoxContainer.new()
	col_row.alignment = BoxContainer.ALIGNMENT_CENTER
	col_row.add_theme_constant_override("separation", 10)
	lv.add_child(col_row)
	var team_cols: Array = [Color(0.96, 0.24, 0.30), Color(0.20, 0.62, 1.0), Color(0.16, 0.86, 0.44), Color(1.0, 0.80, 0.16)]
	for ci in range(team_cols.size()):
		var c_idx: int = ci
		var cb := Button.new()
		cb.focus_mode = Control.FOCUS_NONE
		cb.custom_minimum_size = Vector2(42, 34)
		var csb := StyleBoxFlat.new()
		csb.bg_color = team_cols[ci] as Color
		csb.set_corner_radius_all(10)
		csb.border_color = Color(1, 1, 1, 0.9)
		csb.set_border_width_all(2)
		cb.add_theme_stylebox_override("normal", csb)
		cb.add_theme_stylebox_override("hover", csb)
		cb.add_theme_stylebox_override("pressed", csb)
		cb.pressed.connect(func():
			_preview_team_idx = c_idx
			_refresh_pawn_3d_preview()
		)
		col_row.add_child(cb)

	_pawn_name_lbl = UiTheme.label("Buddy Klasik", 18, GOLD, 4)
	_pawn_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(_pawn_name_lbl)

	_pawn_meta_lbl = UiTheme.label("BAWAAN · COMMON", 12, ACCENT, 2)
	_pawn_meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lv.add_child(_pawn_meta_lbl)

	_pawn_desc_lbl = UiTheme.label("", 12, Color(0.84, 0.92, 1.0), 2)
	_pawn_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pawn_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(_pawn_desc_lbl)

	_pawn_act_btn = Button.new()
	_pawn_act_btn.text = "PAKAI PION INI"
	_pawn_act_btn.focus_mode = Control.FOCUS_NONE
	_pawn_act_btn.custom_minimum_size = Vector2(0, 52)
	_pawn_act_btn.add_theme_font_size_override("font_size", 16)
	_pawn_act_btn.pressed.connect(_on_pawn_action_pressed)
	lv.add_child(_pawn_act_btn)

	# KANAN: Filter Besar + Grid Koleksi Pion Core & Global DLC (62%)
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.size_flags_stretch_ratio = 0.62
	right_v.add_theme_constant_override("separation", 8)
	_pawn_root.add_child(right_v)

	var f_row := HBoxContainer.new()
	f_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f_row.add_theme_constant_override("separation", 8)
	right_v.add_child(f_row)
	for fspec in [["all", "SEMUA"], ["core", "BAWAAN"], ["dlc", "EKSTRA"]]:
		var fid: String = String(fspec[0])
		var fb := Button.new()
		fb.text = String(fspec[1])
		fb.focus_mode = Control.FOCUS_NONE
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.custom_minimum_size = Vector2(0, 48)
		fb.add_theme_font_size_override("font_size", 14)
		fb.pressed.connect(func():
			_pawn_filter = fid
			_refresh_pawn_filter_tabs()
			_rebuild_pawn_grid()
		)
		f_row.add_child(fb)
		_pawn_filter_btns[fid] = fb

	var sync_b := Button.new()
	sync_b.text = "PERBARUI"
	sync_b.custom_minimum_size = Vector2(120, 44)
	EsportsStyle.style_btn(sync_b, "gold", 13, 10)
	sync_b.pressed.connect(func():
		var dlc: Node = get_node_or_null("/root/DlcManager")
		if dlc != null and dlc.has_method("begin_startup_sync"):
			dlc.begin_startup_sync()
			if _status_lbl != null:
				_status_lbl.text = "Memperbarui koleksi karakter..."
	)
	f_row.add_child(sync_b)

	var list_panel := ToonKit.ToonPanel.new("KOLEKSI KARAKTER PION")
	EsportsStyle.apply_to_toon_panel(list_panel, EsportsStyle.CYAN)
	list_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_child(list_panel)

	var nav_bar := HBoxContainer.new()
	nav_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_bar.add_theme_constant_override("separation", 8)
	list_panel.body.add_child(nav_bar)

	var nav_hint := UiTheme.label("Geser vertikal atau ketuk ATAS / BAWAH", 11, ToonStyle.TEXT_SOFT, 1)
	nav_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nav_bar.add_child(nav_hint)

	var up_b: Button = ToonKit.btn("ATAS", "blue", 12, Vector2(82, 34))
	up_b.pressed.connect(func():
		if _pawn_scroll != null:
			_pawn_scroll.scroll_vertical = maxi(0, _pawn_scroll.scroll_vertical - 320)
	)
	nav_bar.add_child(up_b)

	var dn_b: Button = ToonKit.btn("BAWAH", "gold", 12, Vector2(88, 34))
	dn_b.pressed.connect(func():
		if _pawn_scroll != null:
			_pawn_scroll.scroll_vertical += 320
	)
	nav_bar.add_child(dn_b)

	_pawn_scroll = ScrollContainer.new()
	_pawn_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pawn_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pawn_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pawn_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_pawn_scroll.scroll_deadzone = 10
	_pawn_scroll.follow_focus = false
	_pawn_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	list_panel.body.add_child(_pawn_scroll)

	_pawn_grid = GridContainer.new()
	_pawn_grid.columns = 3
	_pawn_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pawn_grid.mouse_filter = Control.MOUSE_FILTER_PASS
	_pawn_grid.add_theme_constant_override("h_separation", 10)
	_pawn_grid.add_theme_constant_override("v_separation", 10)
	_pawn_scroll.add_child(_pawn_grid)

func _switch_category(cid: String) -> void:
	_active_cat = cid
	_page_idx = 0
	_refresh_tabs()
	var is_pawns: bool = (_active_cat == "pawns")
	if _pawn_root != null:
		_pawn_root.visible = is_pawns
	if _grid_panel != null:
		_grid_panel.visible = not is_pawns
	if _pager_box != null:
		_pager_box.visible = not is_pawns
	_refresh_active_view()

func _refresh_active_view() -> void:
	if _active_cat == "pawns":
		_refresh_pawn_filter_tabs()
		_select_pawn(_sel_pawn_id)
	else:
		_rebuild_grid()

func _refresh_tabs() -> void:
	for k in _cat_btns.keys():
		var ent: Dictionary = _cat_btns[k] as Dictionary
		EsportsStyle.style_tab(ent["btn"] as Button, String(k) == _active_cat, ent["col"] as Color, 14)

func _refresh_pawn_filter_tabs() -> void:
	for k in _pawn_filter_btns.keys():
		EsportsStyle.style_tab(_pawn_filter_btns[k] as Button, String(k) == _pawn_filter, EsportsStyle.CYAN, 13)

func _rebuild_pawn_grid() -> void:
	if _pawn_grid == null:
		return
	for ch in _pawn_grid.get_children():
		ch.queue_free()

	var all_p: Array = PawnCatalog.all_pawns()
	var pawns: Array = []
	for p in all_p:
		if _pawn_filter == "all" or String((p as Dictionary).get("source", "core")) == _pawn_filter:
			pawns.append(p)

	var equipped: String = PlayerProfile.pawn_id()
	if pawns.is_empty():
		var emp := UiTheme.label("Belum ada karakter tambahan. Ketuk PERBARUI untuk mengecek koleksi terbaru.", 14, Color(0.76, 0.88, 1.0), 2)
		_pawn_grid.add_child(emp)
		return

	for item in pawns:
		var d: Dictionary = item as Dictionary
		var pid: String = String(d.get("id", ""))
		var is_sel: bool = (pid == _sel_pawn_id)
		var is_eq: bool = (pid == equipped)
		var is_dlc: bool = (String(d.get("source", "core")) == "dlc")
		var is_inst: bool = bool(d.get("installed", false))

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(0, 156)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var rar_col: Color = EsportsStyle.rarity_color(String(d.get("rarity", "RARE")))
		var csb: StyleBoxFlat = EsportsStyle.card_box(
			EsportsStyle.GOLD if is_eq else (EsportsStyle.CYAN if is_sel else rar_col),
			is_sel or is_eq,
			false,
			10,
			8.0
		)
		card.add_theme_stylebox_override("panel", csb)
		var cap_pid: String = pid
		var drag_st := {"down": false, "start": Vector2.ZERO, "last_y": 0.0, "moved": false}
		card.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				var mb := ev as InputEventMouseButton
				if mb.pressed:
					drag_st["down"] = true
					drag_st["start"] = mb.global_position
					drag_st["last_y"] = mb.global_position.y
					drag_st["moved"] = false
				elif bool(drag_st["down"]):
					drag_st["down"] = false
					if not bool(drag_st["moved"]) and mb.global_position.distance_to(drag_st["start"] as Vector2) < 14.0:
						_select_pawn(cap_pid)
			elif ev is InputEventMouseMotion and bool(drag_st["down"]):
				var mm := ev as InputEventMouseMotion
				var dy: float = mm.global_position.y - float(drag_st["last_y"])
				drag_st["last_y"] = mm.global_position.y
				if absf(mm.global_position.y - (drag_st["start"] as Vector2).y) > 8.0:
					drag_st["moved"] = true
				if _pawn_scroll != null and absf(dy) > 0.5:
					_pawn_scroll.scroll_vertical = maxi(0, _pawn_scroll.scroll_vertical - int(round(dy)))
		)
		_pawn_grid.add_child(card)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 5)
		card.add_child(vb)

		var th_rect := TextureRect.new()
		th_rect.custom_minimum_size = Vector2(82, 82)
		th_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		th_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		th_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		th_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tex: Texture2D = PawnCatalog.load_thumb(d)
		if tex != null:
			th_rect.texture = tex
		vb.add_child(th_rect)

		var nm_l := UiTheme.label(String(d.get("name", pid)), 14, GOLD if is_eq else Color(0.98, 0.99, 1.0), 3)
		nm_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nm_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(nm_l)

		var badge_txt: String = "TERPASANG" if is_eq else (("SIAP DIPAKAI" if is_inst else "UNDUH") if is_dlc else "BAWAAN")
		var badge_col: Color = EMERALD if is_eq else (MAGENTA if is_dlc else ACCENT)
		var bg_l := UiTheme.label(badge_txt, 11, badge_col, 2)
		bg_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bg_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(bg_l)

func _select_pawn(pid: String) -> void:
	_sel_pawn_id = pid
	var info: Dictionary = PawnCatalog.find_pawn(pid)
	var is_eq: bool = (pid == PlayerProfile.pawn_id())
	var is_dlc: bool = (String(info.get("source", "core")) == "dlc")
	var is_inst: bool = bool(info.get("installed", false))

	if _pawn_name_lbl != null:
		_pawn_name_lbl.text = String(info.get("name", pid))
	if _pawn_meta_lbl != null:
		_pawn_meta_lbl.text = "%s  ·  %s" % ["EKSTRA" if is_dlc else "BAWAAN", String(info.get("rarity", "RARE"))]
	if _pawn_desc_lbl != null:
		_pawn_desc_lbl.text = String(info.get("desc", ""))
	if _pawn_act_btn != null:
		if is_eq:
			_pawn_act_btn.text = "SEDANG DIPAKAI"
			_pawn_act_btn.disabled = true
			ToonStyle.style_button(_pawn_act_btn, ToonStyle.kind_color("green"), 15, 18)
		elif is_inst:
			_pawn_act_btn.text = "PAKAI PION INI"
			_pawn_act_btn.disabled = false
			ToonStyle.style_button(_pawn_act_btn, ToonStyle.kind_color("gold"), 15, 18)
		else:
			_pawn_act_btn.text = "UNDUH KARAKTER"
			_pawn_act_btn.disabled = false
			ToonStyle.style_button(_pawn_act_btn, ToonStyle.kind_color("orange"), 15, 18)

	_refresh_pawn_3d_preview()
	_rebuild_pawn_grid()

func _refresh_pawn_3d_preview() -> void:
	if _preview_pivot == null:
		return
	for ch in _preview_pivot.get_children():
		ch.queue_free()
	var team_cols: Array = [Color(0.96, 0.24, 0.30), Color(0.20, 0.62, 1.0), Color(0.16, 0.86, 0.44), Color(1.0, 0.80, 0.16)]
	var tcol: Color = team_cols[clampi(_preview_team_idx, 0, team_cols.size() - 1)] as Color
	if _preview_pedestal_mat != null:
		_preview_pedestal_mat.emission = tcol
	var res: Dictionary = PawnCatalog.instantiate_pawn(_sel_pawn_id, tcol)
	var node: Node3D = res.get("node", null) as Node3D
	if node != null:
		_preview_pivot.add_child(node)

func _on_pawn_action_pressed() -> void:
	var info: Dictionary = PawnCatalog.find_pawn(_sel_pawn_id)
	if bool(info.get("installed", false)):
		PlayerProfile.set_pawn_id(_sel_pawn_id)
		if _status_lbl != null:
			_status_lbl.text = "Pion '%s' berhasil dipasang! Langsung aktif di pertandingan." % String(info.get("name", _sel_pawn_id))
		_select_pawn(_sel_pawn_id)
		return
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and dlc.has_method("download_package"):
		dlc.download_package(_sel_pawn_id)
		if _status_lbl != null:
			_status_lbl.text = "Mengunduh karakter '%s'..." % String(info.get("name", _sel_pawn_id))

func _per_page() -> int:
	return 8 if _active_cat == "dice" else PER_PAGE

func _step_page(dir: int) -> void:
	var items: Array = _collect_items()
	var total_pages: int = maxi(1, ceili(float(items.size()) / float(_per_page())))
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

	if _active_cat == "map":
		for bid_v in LudoCatalog.list_board_ids():
			var bid: String = String(bid_v)
			var li: Dictionary = LudoCatalog.get_lock_info(bid)
			var unl: bool = bool(li.get("unlocked", true))
			out.append({
				"id": "board_" + bid,
				"raw_id": bid,
				"kind": "board",
				"buy_id": String(li.get("buy_id", bid)),
				"title": LudoCatalog.get_board_title(bid),
				"sub": LudoCatalog.get_board_subtitle(bid),
				"badge": "MAP EKSTRA" if LudoCatalog.is_dlc_board(bid) else "MAP",
				"unlocked": unl,
				"equipped": false,
				"can_equip": false,
				"can_buy": (not unl) and bool(li.get("can_buy", false)),
				"cost_vp": int(li.get("cost_vp", 0)),
				"hint": String(li.get("hint", "Terkunci")),
				"accent": GOLD,
			})

	elif _active_cat == "dice":
		var base_accents: Array = [
			Color(0.95, 0.26, 0.30), # MERAH
			Color(1.00, 0.80, 0.20), # KUNING
			Color(0.24, 0.68, 1.00), # BIRU
			Color(0.22, 0.84, 0.44), # HIJAU
		]
		var base_labels: Array = ["BASE MERAH", "BASE KUNING", "BASE BIRU", "BASE HIJAU"]
		var d_idx: int = 0
		for did_v in LudoCatalog.list_dice_ids():
			var did: String = String(did_v)
			var dli: Dictionary = LudoCatalog.get_dice_lock_info(did)
			var dunl: bool = bool(dli.get("unlocked", true))
			out.append({
				"id": "dice_" + did,
				"raw_id": did,
				"kind": "dice",
				"slot": "dice",
				"buy_id": String(dli.get("buy_id", did)),
				"title": LudoCatalog.get_dice_title(did),
				"sub": String(base_labels[d_idx % 4]),
				"badge": "DADU EKSTRA" if LudoCatalog.is_dlc_dice(did) else "DADU 3D",
				"unlocked": dunl,
				"equipped": dunl and (did == PlayerProfile.dice_id()),
				"can_equip": dunl and (did != PlayerProfile.dice_id()),
				"can_buy": (not dunl) and bool(dli.get("can_buy", false)),
				"cost_vp": int(dli.get("cost_vp", 0)),
				"min_rp": int(dli.get("min_rp", 0)),
				"unlock_type": String(dli.get("unlock_type", "free")),
				"hint": String(dli.get("hint", "Terkunci")),
				"accent": base_accents[d_idx % 4] as Color,
			})
			d_idx += 1

	elif _active_cat == "emotes":
		for em_v in LudoEmoteCatalog.list_emotes():
			var em: Dictionary = em_v as Dictionary
			var eid: String = String(em.get("id", ""))
			var eli: Dictionary = LudoEmoteCatalog.get_lock_info(eid)
			var eunl: bool = bool(eli.get("unlocked", true))
			var ecat: String = String(em.get("category", "emote"))
			var is_dlc_e: bool = bool(em.get("is_dlc", false))
			out.append({
				"id": "emote_" + eid,
				"raw_id": eid,
				"kind": "emote",
				"buy_id": String(eli.get("buy_id", "dlc_emote_" + eid)),
				"title": "%s %s" % [String(em.get("icon", "✨")), String(em.get("title", eid))],
				"sub": "Objek Lempar 3D ke Lawan" if ecat == "throw" else "Reaksi Emote Gameplay",
				"badge": ("★ EMOTE DLC" if is_dlc_e else ("LEMPAR 3D" if ecat == "throw" else "EMOTE")),
				"unlocked": eunl,
				"equipped": false,
				"can_equip": false,
				"can_buy": (not eunl) and bool(eli.get("can_buy", false)),
				"cost_vp": int(eli.get("cost_vp", 0)),
				"hint": String(eli.get("hint", "Terkunci")),
				"accent": GOLD if ecat == "throw" else MAGENTA,
			})

	elif _active_cat == "flag":
		for fid_v in LudoCatalog.list_flag_ids():
			var fid: String = String(fid_v)
			var fli: Dictionary = LudoCatalog.get_flag_lock_info(fid)
			var funl: bool = bool(fli.get("unlocked", true))
			out.append({
				"id": "flag_" + fid,
				"raw_id": fid,
				"kind": "flag",
				"buy_id": String(fli.get("buy_id", fid)),
				"title": LudoCatalog.get_flag_title(fid),
				"sub": "Bendera markas tim 3D",
				"badge": "BENDERA EKSTRA" if LudoCatalog.is_dlc_flag(fid) else "BENDERA",
				"unlocked": funl,
				"equipped": false,
				"can_equip": false,
				"can_buy": (not funl) and bool(fli.get("can_buy", false)),
				"cost_vp": int(fli.get("cost_vp", 0)),
				"hint": String(fli.get("hint", "Terkunci")),
				"accent": Color(1.0, 0.56, 0.30),
			})

	elif _active_cat == "bgm":
		var sfx_n: Node = get_node_or_null("/root/Sfx")
		var cur_bgm: String = String(sfx_n.get("active_bgm_id")) if (sfx_n != null and "active_bgm_id" in sfx_n) else "default"
		var bgm_list: Array = (sfx_n.call("list_available_bgms") as Array) if (sfx_n != null and sfx_n.has_method("list_available_bgms")) else []
		for bi_v in bgm_list:
			if not (bi_v is Dictionary):
				continue
			var bi: Dictionary = bi_v as Dictionary
			var bid: String = String(bi.get("id", ""))
			if bid == "":
				continue
			var is_builtin_b: bool = (bid == "default" or bid == "lobby_classic")
			var bli: Dictionary = bi.get("lock", {}) as Dictionary
			var bunl: bool = bool(bi.get("unlocked", bli.get("unlocked", true)))
			var binst: bool = bool(bi.get("installed", is_builtin_b))
			var beq: bool = (cur_bgm == bid)
			var bdesc: String = String(bi.get("description", "")).strip_edges()
			if bdesc == "":
				bdesc = "Musik latar resmi 3D Ludo" if is_builtin_b else ("Musik latar siap diputar" if binst else "Ketuk PAKAI untuk mengunduh & memutar")
			var bbadge: String = "BAWAAN" if is_builtin_b else ("TERUNDUH" if binst else "★ MUSIK BARU")
			out.append({
				"id": "bgm_" + bid,
				"raw_id": bid,
				"kind": "bgm",
				"slot": "bgm",
				"buy_id": String(bli.get("buy_id", "dlc_" + bid)),
				"title": String(bi.get("title", bid)),
				"sub": bdesc,
				"badge": bbadge,
				"unlocked": bunl,
				"equipped": beq,
				"in_playlist": bool(sfx_n.call("is_in_playlist", bid)) if (sfx_n != null and sfx_n.has_method("is_in_playlist")) else false,
				"can_equip": bunl and not beq,
				"can_buy": (not bunl) and bool(bli.get("can_buy", false)),
				"cost_vp": int(bli.get("cost_vp", 0)),
				"unlock_type": String(bli.get("unlock_type", "free")),
				"min_rp": int(bli.get("min_rp", 0)),
				"hint": String(bli.get("hint", "Terkunci")),
				"accent": Color(0.46, 0.58, 1.0),
			})

	elif _active_cat == "cosmetics":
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
					"raw_id": iid,
					"kind": "cosmetic",
					"buy_id": iid,
					"slot": sl,
					"title": String(it.get("name", iid)),
					"sub": String(it.get("desc", "Kosmetik pion Buddy")),
					"badge": sl.to_upper(),
					"unlocked": is_own,
					"equipped": is_eq,
					"can_equip": is_own and not is_eq,
					"can_buy": (not is_own) and cost > 0,
					"cost_vp": cost,
					"hint": "Butuh %d VP" % cost,
					"accent": EMERALD,
				})

	return out

func _refresh_bgm_bar() -> void:
	if _bgm_bar == null:
		return
	var is_bgm_tab: bool = (_active_cat == "bgm")
	_bgm_bar.visible = is_bgm_tab
	if not is_bgm_tab:
		return
	var sfx_b: Node = get_node_or_null("/root/Sfx")
	var mode_s: String = String(sfx_b.call("get_bgm_mode")) if (sfx_b != null and sfx_b.has_method("get_bgm_mode")) else "map"
	var pl_arr: Array = (sfx_b.call("get_bgm_playlist") as Array) if (sfx_b != null and sfx_b.has_method("get_bgm_playlist")) else []
	var now_t: String = String(sfx_b.call("get_active_bgm_title")) if (sfx_b != null and sfx_b.has_method("get_active_bgm_title")) else "Bawaan"
	if _bgm_mode_btn != null:
		if mode_s == "playlist":
			_bgm_mode_btn.text = "MODE: PLAYLIST SAYA (%d)" % pl_arr.size()
			EsportsStyle.style_btn(_bgm_mode_btn, "emerald", 13, 10)
		else:
			_bgm_mode_btn.text = "MODE: BAWAAN MAP"
			EsportsStyle.style_btn(_bgm_mode_btn, "cyan", 13, 10)
	if _bgm_next_btn != null:
		_bgm_next_btn.visible = (mode_s == "playlist" and pl_arr.size() > 1)
	if _bgm_now_lbl != null:
		_bgm_now_lbl.text = "Sedang diputar: %s" % now_t

func _rebuild_grid() -> void:
	if _grid == null:
		return
	_refresh_bgm_bar()
	_grid.columns = 4 if _active_cat == "dice" else 3
	for ch in _grid.get_children():
		ch.queue_free()

	var items: Array = _collect_items()
	var pp: int = _per_page()
	var total_pages: int = maxi(1, ceili(float(items.size()) / float(pp)))
	_page_idx = clampi(_page_idx, 0, total_pages - 1)
	if _page_lbl != null:
		_page_lbl.text = "%d / %d" % [_page_idx + 1, total_pages]

	var start_i: int = _page_idx * pp
	var end_i: int = mini(items.size(), start_i + pp)
	for i in range(start_i, end_i):
		_grid.add_child(_make_card(items[i] as Dictionary))

func _resolve_card_texture(it: Dictionary) -> Texture2D:
	var kind: String = String(it.get("kind", ""))
	var raw_id: String = String(it.get("raw_id", it.get("id", "")))
	if kind == "board":
		var bt: Texture2D = LudoCatalog.get_thumb_texture(raw_id)
		if bt != null:
			return bt
	elif kind == "dice":
		var dct: Texture2D = LudoCatalog.get_dice_thumb_texture(raw_id)
		if dct != null:
			return dct
	elif kind == "bgm" and raw_id.begins_with("bgm_"):
		var map_slug: String = raw_id.substr(4)
		var mt: Texture2D = LudoCatalog.get_thumb_texture(map_slug)
		if mt != null:
			return mt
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
	if kind == "flag":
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
	var rar_accent: Color = EsportsStyle.GOLD if is_eq else (EsportsStyle.EMERALD if is_unl else EsportsStyle.CYAN)
	var csb: StyleBoxFlat = EsportsStyle.card_box(rar_accent, is_eq, not is_unl, 12, 0.0)
	card.add_theme_stylebox_override("panel", csb)

	var art := TextureRect.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = _resolve_card_texture(it)
	if tex != null:
		art.texture = tex
	card.add_child(art)

	var vig := TextureRect.new()
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.texture = _make_card_vignette()
	card.add_child(vig)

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
	top_hb.add_child(ToonKit.ToonPill.new(String(it.get("badge", "ITEM")), ToonStyle.PANEL_BLUE, Color(1, 1, 1), 11))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_child(sp)

	var cost_v: int = int(it.get("cost_vp", 0))
	var req_rp: int = int(it.get("min_rp", 0))
	var is_rank_item: bool = (String(it.get("unlock_type", "")) == "rank" and req_rp > 0)
	var price_txt: String = ("RANK %d PTS" % req_rp) if is_rank_item else ("GRATIS" if cost_v <= 0 else "%d VP" % cost_v)
	var price_col: Color = Color(0.84, 0.42, 1.0) if is_rank_item else (LobbyKit.GREEN if cost_v <= 0 else GOLD)
	top_hb.add_child(ToonKit.ToonPill.new(price_txt, price_col, ToonStyle.INK_BLUE if price_col == GOLD else Color(1, 1, 1), 11))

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

	if String(it.get("kind", "")) == "bgm" and is_unl:
		var bgm_row := HBoxContainer.new()
		bgm_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bgm_row.add_theme_constant_override("separation", 6)
		var raw_b: String = String(it.get("raw_id", ""))
		var ttl_b: String = String(it.get("title", raw_b))
		var in_pl: bool = bool(it.get("in_playlist", false))

		var play_b: Button = ToonKit.done_btn("DIPUTAR", 13, Vector2(0, 44)) if is_eq else ToonKit.btn("PUTAR", "blue", 13, Vector2(0, 44))
		play_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not is_eq:
			play_b.pressed.connect(func():
				var sfx_eq: Node = get_node_or_null("/root/Sfx")
				if sfx_eq != null and sfx_eq.has_method("set_active_bgm"):
					var ok_bgm: bool = bool(sfx_eq.call("set_active_bgm", raw_b))
					if _status_lbl != null:
						_status_lbl.text = ("%s diputar! Musik latar aktif diperbarui." % ttl_b) if ok_bgm else ("Mengunduh %s... Akan diputar otomatis begitu selesai." % ttl_b)
				_rebuild_grid()
			)
		bgm_row.add_child(play_b)

		var pl_b: Button = ToonKit.btn("✓ PLAYLIST" if in_pl else "+ PLAYLIST", "green" if in_pl else "slate", 12, Vector2(0, 44))
		pl_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pl_b.pressed.connect(func():
			var sfx_pl: Node = get_node_or_null("/root/Sfx")
			if sfx_pl != null and sfx_pl.has_method("toggle_playlist_track"):
				var added: bool = bool(sfx_pl.call("toggle_playlist_track", raw_b))
				if _status_lbl != null:
					_status_lbl.text = ("%s ditambahkan ke Playlist Saya!" % ttl_b) if added else ("%s dihapus dari Playlist Saya." % ttl_b)
			_rebuild_grid()
		)
		bgm_row.add_child(pl_b)
		vb.add_child(bgm_row)
		return card

	var act_btn: Button
	if is_eq:
		act_btn = ToonKit.done_btn("TERPAKAI", 14, Vector2(0, 44))
	elif bool(it.get("can_equip", false)):
		act_btn = ToonKit.btn("PAKAI", "blue", 14, Vector2(0, 44))
		var sl: String = String(it.get("slot", "hat"))
		var iid: String = String(it.get("id", ""))
		var raw_eq: String = String(it.get("raw_id", iid))
		var ttl_eq: String = String(it.get("title", raw_eq))
		act_btn.pressed.connect(func():
			if sl == "dice":
				PlayerProfile.set_dice_id(raw_eq)
				if _status_lbl != null:
					_status_lbl.text = "%s dipasang! Dadu 3D ini langsung dipakai saat main." % ttl_eq
			elif sl == "bgm":
				var sfx_eq: Node = get_node_or_null("/root/Sfx")
				if sfx_eq != null and sfx_eq.has_method("set_active_bgm"):
					var ok_bgm: bool = bool(sfx_eq.call("set_active_bgm", raw_eq))
					if _status_lbl != null:
						_status_lbl.text = ("%s diputar! Musik latar aktif diperbarui." % ttl_eq) if ok_bgm else ("Mengunduh %s... Akan diputar otomatis begitu selesai." % ttl_eq)
			else:
				var rc: Node = get_node_or_null("/root/RankingClient")
				if rc != null and rc.has_method("equip_cosmetic"):
					rc.call("equip_cosmetic", sl, iid)
			_rebuild_grid()
		)
	elif is_unl:
		act_btn = ToonKit.done_btn("TERBUKA", 14, Vector2(0, 44))
	elif bool(it.get("can_buy", false)):
		act_btn = ToonKit.btn("BUKA (%d VP)" % cost_v, "gold", 14, Vector2(0, 44))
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
		act_btn = ToonKit.btn(h_txt if h_txt != "" else "TERKUNCI", "slate", 13, Vector2(0, 44))
		act_btn.disabled = true

	act_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(act_btn)
	return card
