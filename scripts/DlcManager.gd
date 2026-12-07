extends Node
# DlcManager.gd — Sistem DLC Hybrid (Tahap 1) untuk The Cup Tip.
# - Mengambil manifest paket aktif dari https://thecuptip.nufat.id/api/dlc.
# - Paket required=1 otomatis diunduh saat Startup Loading Screen (LauncherScreen.gd).
# - Paket required=0 siap diunduh on-demand dari Lobi (download_package).
# - Mendukung: map (JSON + thumbnail), cosmetic (.glb/.png/.json), config (.json), & pck (Godot .pck).
# - Verifikasi SHA-256 (opsional) + validasi JSON peta + atomic rename .tmp -> target + cache disk offline.

signal manifest_loaded(packages: Array)
signal package_installed(pkg_id: String, kind: String)
signal dlc_updated()

const DEFAULT_API_BASE: String = "https://thecuptip.nufat.id"
const GAME_ID: String = "ludo3d"
const DLC_ROOT: String = "user://dlc"
const MANIFEST_PATH: String = "user://dlc/manifest.json"
const QA_USER_CFG_PATH: String = "user://qa_mode.cfg"
const QA_BUILD_CFG_PATH: String = "res://qa_build.cfg"
const MapLoader = preload("res://scripts/MapLoader.gd")
const UiTheme = preload("res://scripts/UiTheme.gd")

var api_base: String = DEFAULT_API_BASE
var packages: Array = []
var last_debug_status: String = ""
var _server_time_offset: int = 0
var _qa_mode_enabled: bool = false
var _qa_build_baked: bool = false
var _qa_key: String = ""

var _installed: Dictionary = {}
var _thumb_tex_cache: Dictionary = {}        # pkg_id -> {version, sha256, kind, path, thumb_path}
var _mounted_pcks: Dictionary = {}     # pkg_id -> true
var _http_manifest: HTTPRequest = null
var _http_dl: HTTPRequest = null
var _http_track: HTTPRequest = null

var _dl_queue: Array = []              # [{pkg, is_thumb, url, dest}]
var _dl_active: Dictionary = {}
var _track_queue: Array = []
var _track_busy: bool = false

var _sync_started: bool = false
var _manifest_done: bool = false
var _manifest_retries: int = 0
var _sync_total: int = 1
var _sync_done: int = 0
var _sync_started_ms: int = 0
var _sync_failed: int = 0
var _sync_analytics_sent: bool = false


func _ready() -> void:
	_ensure_dirs()

	_http_manifest = HTTPRequest.new()
	_http_manifest.timeout = 18.0
	_http_manifest.accept_gzip = false
	add_child(_http_manifest)
	_http_manifest.request_completed.connect(_on_manifest_done)

	_http_dl = HTTPRequest.new()
	_http_dl.timeout = 25.0
	_http_dl.accept_gzip = false
	add_child(_http_dl)
	_http_dl.request_completed.connect(_on_dl_done)

	_http_track = HTTPRequest.new()
	_http_track.timeout = 8.0
	_http_track.accept_gzip = false
	add_child(_http_track)
	_http_track.request_completed.connect(_on_track_done)

	_load_qa_config()
	_load_local_manifest()
	_mount_all_installed_pcks()
	call_deferred("_bind_ranking_signals")


func _load_qa_config() -> void:
	_qa_mode_enabled = false
	_qa_build_baked = false
	_qa_key = ""
	if FileAccess.file_exists(QA_BUILD_CFG_PATH):
		var cf := ConfigFile.new()
		if cf.load(QA_BUILD_CFG_PATH) == OK:
			var ch: String = String(cf.get_value("qa", "channel", "review")).strip_edges().to_lower()
			var k: String = String(cf.get_value("qa", "qa_key", "QA-LUDO-2026")).strip_edges()
			if ch == "review" or ch == "qa":
				_qa_build_baked = true
				_qa_mode_enabled = true
				_qa_key = k
				return
	if FileAccess.file_exists(QA_USER_CFG_PATH):
		var ucf := ConfigFile.new()
		if ucf.load(QA_USER_CFG_PATH) == OK:
			if bool(ucf.get_value("qa", "enabled", false)):
				_qa_mode_enabled = true
				_qa_key = String(ucf.get_value("qa", "qa_key", "")).strip_edges()


func is_qa_mode() -> bool:
	return _qa_mode_enabled


func is_qa_build() -> bool:
	return _qa_build_baked


func get_qa_channel() -> String:
	return "review" if _qa_mode_enabled else "published"


func enable_qa_mode(code: String) -> void:
	_qa_mode_enabled = true
	_qa_key = code.strip_edges()
	var ucf := ConfigFile.new()
	ucf.set_value("qa", "enabled", true)
	ucf.set_value("qa", "qa_key", _qa_key)
	ucf.save(QA_USER_CFG_PATH)
	refresh_now()


func disable_qa_mode() -> void:
	if _qa_build_baked:
		return
	_qa_mode_enabled = false
	_qa_key = ""
	if FileAccess.file_exists(QA_USER_CFG_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(QA_USER_CFG_PATH))
	refresh_now()


func refresh_now() -> void:
	_manifest_retries = 0
	_request_manifest()


func _bind_ranking_signals() -> void:
	var rc: Node = get_node_or_null("/root/RankingClient")
	if rc == null:
		return
	if rc.has_signal("shop_loaded"):
		rc.connect("shop_loaded", func(_ok: bool, _d: Dictionary): dlc_updated.emit())
	if rc.has_signal("item_purchased"):
		rc.connect("item_purchased", func(_ok: bool, _id: String, _msg: String): dlc_updated.emit())
	if rc.has_signal("mission_claimed"):
		rc.connect("mission_claimed", func(_ok: bool, _mid: String, _xp: int, _rp: int): dlc_updated.emit())


func _ensure_dirs() -> void:
	for d in [DLC_ROOT, DLC_ROOT + "/maps", DLC_ROOT + "/tracks", DLC_ROOT + "/stadiums", DLC_ROOT + "/ludo", DLC_ROOT + "/dice", DLC_ROOT + "/flags", DLC_ROOT + "/bgm", DLC_ROOT + "/pawns", DLC_ROOT + "/cosmetics", DLC_ROOT + "/pcks", DLC_ROOT + "/config"]:
		DirAccess.make_dir_recursive_absolute(d)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(d))


func _safe_id(raw: String) -> String:
	var s: String = raw.strip_edges().to_lower()
	var out: String = ""
	for i in range(s.length()):
		var ch: String = s.substr(i, 1)
		var code: int = ch.unicode_at(0)
		var ok: bool = (code >= 48 and code <= 57) or (code >= 97 and code <= 122) or ch == "_" or ch == "-"
		out += ch if ok else "_"
	return out if out != "" else "dlc"


func _dest_path_for(pkg_id: String, kind: String, url: String) -> String:
	var sid: String = _safe_id(pkg_id)
	if kind == "map":
		return "%s/maps/%s.json" % [DLC_ROOT, sid]
	if kind == "track":
		return "%s/tracks/%s.json" % [DLC_ROOT, sid]
	if kind == "stadium":
		return "%s/stadiums/%s.json" % [DLC_ROOT, sid]
	if kind == "ludo":
		return "%s/ludo/%s.json" % [DLC_ROOT, sid]
	if kind == "dice":
		var c_url: String = url.split("?")[0].to_lower()
		if c_url.ends_with(".json"):
			return "%s/dice/%s.json" % [DLC_ROOT, sid]
		return "%s/dice/%s.img" % [DLC_ROOT, sid]
	if kind == "flag":
		var f_url: String = url.split("?")[0].to_lower()
		if f_url.ends_with(".json"):
			return "%s/flags/%s.json" % [DLC_ROOT, sid]
		return "%s/flags/%s.img" % [DLC_ROOT, sid]
	if kind == "bgm":
		var b_url: String = url.split("?")[0].to_lower()
		if b_url.ends_with(".ogg"):
			return "%s/bgm/%s.ogg" % [DLC_ROOT, sid]
		return "%s/bgm/%s.mp3" % [DLC_ROOT, sid]
	if kind == "pawn":
		return "%s/pawns/%s.glb" % [DLC_ROOT, sid]
	if kind == "pck":
		return "%s/pcks/%s.pck" % [DLC_ROOT, sid]
	if kind == "config":
		return "%s/config/%s.json" % [DLC_ROOT, sid]
	# cosmetic: pertahankan ekstensi bila dikenali
	var clean_url: String = url.split("?")[0].to_lower()
	var ext: String = "bin"
	for cand in ["glb", "gltf", "png", "jpg", "jpeg", "webp", "json"]:
		if clean_url.ends_with("." + cand):
			ext = cand
			break
	return "%s/cosmetics/%s.%s" % [DLC_ROOT, sid, ext]


func _thumb_path_for(pkg_id: String) -> String:
	return "%s/maps/%s.img" % [DLC_ROOT, _safe_id(pkg_id)]


func _load_local_manifest() -> void:
	if not FileAccess.file_exists(MANIFEST_PATH):
		return
	var txt: String = FileAccess.get_file_as_string(MANIFEST_PATH)
	var parsed: Variant = JSON.parse_string(txt)
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed as Dictionary
	if d.get("packages") is Array:
		packages = d["packages"] as Array
	if d.get("installed") is Dictionary:
		_installed = d["installed"] as Dictionary


func _write_bytes_safe(dest: String, data: PackedByteArray) -> bool:
	_ensure_dirs()
	var tmp: String = dest + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f != null:
		f.store_buffer(data)
		f.close()
		var ren_err: int = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), ProjectSettings.globalize_path(dest))
		if ren_err == OK:
			return true
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	var f2: FileAccess = FileAccess.open(dest, FileAccess.WRITE)
	if f2 != null:
		f2.store_buffer(data)
		f2.close()
		return true
	return false


func _save_local_manifest() -> void:
	_ensure_dirs()
	var payload: Dictionary = {
		"packages": packages,
		"installed": _installed,
		"updated_unix": int(Time.get_unix_time_from_system()),
	}
	var f: FileAccess = FileAccess.open(MANIFEST_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(payload))
	f.close()


func _mount_all_installed_pcks() -> void:
	for k in _installed.keys():
		var rec: Variant = _installed[k]
		if rec is Dictionary and String((rec as Dictionary).get("kind", "")) == "pck":
			var p: String = String((rec as Dictionary).get("path", ""))
			if p != "" and FileAccess.file_exists(p):
				_mount_pck(String(k), p)


func _mount_pck(pkg_id: String, path: String) -> bool:
	if _mounted_pcks.has(pkg_id):
		return true
	if not FileAccess.file_exists(path):
		return false
	var ok: bool = ProjectSettings.load_resource_pack(path, false)
	if ok:
		_mounted_pcks[pkg_id] = true
	else:
		push_warning("DlcManager: gagal mount .pck '%s' dari %s" % [pkg_id, path])
	return ok


func begin_startup_sync() -> void:
	_sync_started = true
	_sync_started_ms = Time.get_ticks_msec()
	_sync_failed = 0
	_sync_analytics_sent = false
	_manifest_done = false
	_manifest_retries = 0
	_sync_total = 1
	_sync_done = 0
	_request_manifest()


func _request_manifest() -> void:
	if _http_manifest == null:
		_manifest_done = true
		_sync_done = 1
		return
	_http_manifest.cancel_request()
	var url: String = "%s/api/dlc?game=%s" % [api_base.rstrip("/"), GAME_ID]
	if _qa_mode_enabled and _qa_key != "":
		url += "&channel=review&qa_key=%s" % _qa_key.uri_encode()
	var err: int = _http_manifest.request(url)
	if err != OK:
		_manifest_done = true
		_sync_done = 1


func _on_manifest_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		_manifest_retries = 0
		var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
		if parsed is Dictionary and bool((parsed as Dictionary).get("ok", false)):
			var pd: Dictionary = parsed as Dictionary
			if pd.has("server_unix") and int(pd["server_unix"]) > 0:
				_server_time_offset = int(pd["server_unix"]) - int(Time.get_unix_time_from_system())
			var raw_list: Variant = pd.get("packages", [])
			if raw_list is Array:
				packages = raw_list as Array
				_prune_removed_packages()
				last_debug_status = "DLC manifest OK (%d)" % packages.size()
				_save_local_manifest()
				for item in packages:
					if item is Dictionary:
						var p: Dictionary = item as Dictionary
						var is_req: bool = int(p.get("required", 1)) == 1
						var is_act: bool = int(p.get("active", 1)) == 1
						var k_s: String = String(p.get("kind", "")).strip_edges().to_lower()
						if k_s == "pawn" and _is_core_pawn_id(String(p.get("id", ""))):
							continue
						# Semua aset Mabar Ludo (map, dadu, pion, bendera, emote/GIF) selalu auto-load agar tampil sinkron saat Mabar
						var pid_lo: String = String(p.get("id", "")).strip_edges().to_lower()
						var is_mabar_asset: bool = (k_s == "ludo" or k_s == "dice" or k_s == "pawn" or k_s == "flag" or pid_lo.begins_with("emote_"))
						if is_act and (is_req or is_mabar_asset):
							_enqueue_pkg_if_needed(p, false)
		else:
			last_debug_status = "DLC ERR manifest parse (b=%d)" % body.size()
			dlc_updated.emit()
	else:
		last_debug_status = "DLC ERR manifest r=%d c=%d" % [result, code]
		dlc_updated.emit()
		if _manifest_retries < 2 and is_inside_tree():
			_manifest_retries += 1
			get_tree().create_timer(1.5).timeout.connect(_request_manifest, CONNECT_ONE_SHOT)
			return
	_manifest_done = true
	_sync_done += 1
	_sync_total = maxi(_sync_total, _sync_done + _dl_queue.size() + (0 if _dl_active.is_empty() else 1))
	manifest_loaded.emit(packages)
	dlc_updated.emit()
	_pump_downloads()


func _enqueue_thumb_only(pkg: Dictionary) -> bool:
	var pid: String = _safe_id(String(pkg.get("id", "")))
	var thumb_url: String = String(pkg.get("thumb_url", "")).strip_edges()
	if pid == "" or not thumb_url.begins_with("http"):
		return false
	var tdest: String = _thumb_path_for(pid)
	var rec: Dictionary = _installed.get(pid, {}) as Dictionary
	var local_turl: String = String(rec.get("thumb_url", ""))
	if local_turl == thumb_url and FileAccess.file_exists(tdest):
		return false
	if _is_queued_dest(tdest):
		return false
	_dl_queue.append({
		"pkg": pkg,
		"pkg_id": pid,
		"is_thumb": true,
		"url": thumb_url,
		"dest": tdest,
	})
	return true


func _enqueue_pkg_if_needed(pkg: Dictionary, force: bool) -> bool:
	var pid: String = _safe_id(String(pkg.get("id", "")))
	var url: String = String(pkg.get("url", "")).strip_edges()
	var kind: String = String(pkg.get("kind", "map")).strip_edges().to_lower()
	var ver: int = maxi(1, int(pkg.get("version", 1)))
	if pid == "" or not url.begins_with("http"):
		return false

	var dest: String = _dest_path_for(pid, kind, url)
	var rec: Dictionary = _installed.get(pid, {}) as Dictionary
	var local_ver: int = int(rec.get("version", 0))
	var local_path: String = String(rec.get("path", dest))
	var needs_main: bool = force or local_ver < ver or not FileAccess.file_exists(local_path)

	var queued: bool = false
	if needs_main and not _is_queued_dest(dest):
		_dl_queue.append({
			"pkg": pkg,
			"pkg_id": pid,
			"is_thumb": false,
			"url": url,
			"dest": dest,
		})
		queued = true

	var thumb_url: String = String(pkg.get("thumb_url", "")).strip_edges()
	var skip_dup_thumb: bool = (kind == "flag" or kind == "dice") and thumb_url == url
	if not skip_dup_thumb and (kind == "map" or kind == "track" or kind == "stadium" or kind == "ludo" or kind == "dice" or kind == "flag" or kind == "pawn") and thumb_url.begins_with("http"):
		var tdest: String = _thumb_path_for(pid)
		var local_turl: String = String(rec.get("thumb_url", ""))
		var needs_thumb: bool = force or local_ver < ver or local_turl != thumb_url or not FileAccess.file_exists(tdest)
		if needs_thumb and not _is_queued_dest(tdest):
			_dl_queue.append({
				"pkg": pkg,
				"pkg_id": pid,
				"is_thumb": true,
				"url": thumb_url,
				"dest": tdest,
			})
			queued = true

	return queued


func _is_queued_dest(dest: String) -> bool:
	if not _dl_active.is_empty() and String(_dl_active.get("dest", "")) == dest:
		return true
	for q in _dl_queue:
		if q is Dictionary and String((q as Dictionary).get("dest", "")) == dest:
			return true
	return false


func _pump_downloads() -> void:
	if not _dl_active.is_empty() or _dl_queue.is_empty():
		if _manifest_done and _dl_active.is_empty() and _dl_queue.is_empty() and not _sync_analytics_sent:
			_sync_analytics_sent = true
			AnalyticsManager.log_event("dlc_autoload_done", {
				"total_items": _sync_total,
				"failed_count": _sync_failed,
				"load_ms": maxi(0, Time.get_ticks_msec() - _sync_started_ms),
			})
		return
	if _http_dl == null:
		_dl_queue.clear()
		return
	var job: Dictionary = _dl_queue.pop_front() as Dictionary
	_dl_active = job
	var pkg_info: Dictionary = job.get("pkg", {}) as Dictionary
	var pkg_kind: String = String(pkg_info.get("kind", "")).to_lower()
	var size_b: int = int(pkg_info.get("size_bytes", 0))
	if not bool(job.get("is_thumb", false)) and (pkg_kind == "pck" or size_b > 2000000):
		_http_dl.timeout = clampf(30.0 + float(size_b) / 100000.0, 60.0, 180.0)
	else:
		_http_dl.timeout = 25.0
	var err: int = _http_dl.request(String(job.get("url", "")))
	if err != OK:
		_dl_active = {}
		_sync_done += 1
		_pump_downloads()


func _sha256_bytes(data: PackedByteArray) -> String:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(data)
	return hc.finish().hex_encode().to_lower()


func _on_dl_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var job: Dictionary = _dl_active
	_dl_active = {}

	if not job.is_empty() and result == HTTPRequest.RESULT_SUCCESS and code == 200 and body.size() > 0:
		var pkg: Dictionary = job.get("pkg", {}) as Dictionary
		var pid: String = String(job.get("pkg_id", ""))
		var is_thumb: bool = bool(job.get("is_thumb", false))
		var dest: String = String(job.get("dest", ""))
		var kind: String = String(pkg.get("kind", "map")).strip_edges().to_lower()
		var ok_valid: bool = true

		if not is_thumb:
			var expected_sha: String = String(pkg.get("sha256", "")).strip_edges().to_lower()
			if expected_sha != "":
				var actual_sha: String = _sha256_bytes(body)
				if actual_sha != expected_sha:
					push_error("DlcManager: SHA-256 tidak cocok untuk '%s' (dapat %s, harap %s)" % [pid, actual_sha, expected_sha])
					last_debug_status = "DLC ERR sha %s (b=%d)" % [pid, body.size()]
					dlc_updated.emit()
					ok_valid = false
			if ok_valid and kind == "map":
				var err_msg: String = MapLoader.validate_json_text(body.get_string_from_utf8())
				if err_msg != "":
					push_error("DlcManager: JSON map '%s' tidak valid: %s" % [pid, err_msg])
					last_debug_status = "DLC ERR json %s: %s" % [pid, err_msg]
					dlc_updated.emit()
					ok_valid = false
			elif ok_valid and kind == "track":
				var parsed_trk: Variant = JSON.parse_string(body.get_string_from_utf8())
				if typeof(parsed_trk) != TYPE_DICTIONARY or not ((parsed_trk as Dictionary).get("pts") is Array):
					push_error("DlcManager: JSON track '%s' tidak valid (butuh pts Array)" % pid)
					last_debug_status = "DLC ERR track %s" % pid
					dlc_updated.emit()
					ok_valid = false
			elif ok_valid and kind == "stadium":
				var parsed_std: Variant = JSON.parse_string(body.get_string_from_utf8())
				if typeof(parsed_std) != TYPE_DICTIONARY or (not (parsed_std as Dictionary).has("title") and not (parsed_std as Dictionary).has("pitch_color") and not (parsed_std as Dictionary).has("outer_color")):
					push_error("DlcManager: JSON stadium '%s' tidak valid" % pid)
					last_debug_status = "DLC ERR stadium %s" % pid
					dlc_updated.emit()
					ok_valid = false
			elif ok_valid and kind == "config":
				var parsed_cfg: Variant = JSON.parse_string(body.get_string_from_utf8())
				if typeof(parsed_cfg) != TYPE_DICTIONARY and typeof(parsed_cfg) != TYPE_ARRAY:
					push_error("DlcManager: JSON config '%s' tidak valid" % pid)
					last_debug_status = "DLC ERR cfg %s" % pid
					dlc_updated.emit()
					ok_valid = false
			elif ok_valid and kind == "ludo":
				var parsed_ludo: Variant = JSON.parse_string(body.get_string_from_utf8())
				if typeof(parsed_ludo) != TYPE_DICTIONARY:
					push_error("DlcManager: JSON ludo '%s' tidak valid" % pid)
					last_debug_status = "DLC ERR ludo %s" % pid
					dlc_updated.emit()
					ok_valid = false
			elif ok_valid and kind == "dice":
				var is_png: bool = body.size() >= 8 and body[0] == 0x89 and body[1] == 0x50 and body[2] == 0x4E and body[3] == 0x47
				var is_jpg: bool = body.size() >= 3 and body[0] == 0xFF and body[1] == 0xD8
				var is_webp: bool = body.size() >= 12 and body[0] == 0x52 and body[1] == 0x49 and body[2] == 0x46 and body[3] == 0x46 and body[8] == 0x57 and body[9] == 0x45 and body[10] == 0x42 and body[11] == 0x50
				var is_json_d: bool = false
				if not (is_png or is_jpg or is_webp):
					var parsed_d: Variant = JSON.parse_string(body.get_string_from_utf8())
					is_json_d = (typeof(parsed_d) == TYPE_DICTIONARY)
				if not (is_png or is_jpg or is_webp or is_json_d):
					push_error("DlcManager: File dice '%s' bukan PNG/JPG/WEBP atau JSON valid" % pid)
					last_debug_status = "DLC ERR dice %s" % pid
					dlc_updated.emit()
					ok_valid = false
				elif is_json_d and not dest.ends_with(".json"):
					var old_img: String = dest
					dest = "%s/dice/%s.json" % [DLC_ROOT, _safe_id(pid)]
					if FileAccess.file_exists(old_img):
						DirAccess.remove_absolute(ProjectSettings.globalize_path(old_img))
			elif ok_valid and kind == "pawn":
				var is_glb: bool = body.size() >= 12 and body[0] == 0x67 and body[1] == 0x6C and body[2] == 0x54 and body[3] == 0x46
				if not is_glb:
					push_error("DlcManager: File pawn '%s' bukan binary GLB valid" % pid)
					last_debug_status = "DLC ERR pawn %s" % pid
					dlc_updated.emit()
					ok_valid = false
			elif ok_valid and kind == "flag":
				var f_png: bool = body.size() >= 8 and body[0] == 0x89 and body[1] == 0x50 and body[2] == 0x4E and body[3] == 0x47
				var f_jpg: bool = body.size() >= 3 and body[0] == 0xFF and body[1] == 0xD8
				var f_webp: bool = body.size() >= 12 and body[0] == 0x52 and body[1] == 0x49 and body[2] == 0x46 and body[3] == 0x46 and body[8] == 0x57 and body[9] == 0x45 and body[10] == 0x42 and body[11] == 0x50
				var f_json: bool = false
				if not (f_png or f_jpg or f_webp):
					var parsed_f: Variant = JSON.parse_string(body.get_string_from_utf8())
					f_json = (typeof(parsed_f) == TYPE_DICTIONARY)
				if not (f_png or f_jpg or f_webp or f_json):
					push_error("DlcManager: File flag '%s' bukan PNG/JPG/WEBP atau JSON valid" % pid)
					last_debug_status = "DLC ERR flag %s" % pid
					dlc_updated.emit()
					ok_valid = false
				elif f_json and not dest.ends_with(".json"):
					var old_fimg: String = dest
					dest = "%s/flags/%s.json" % [DLC_ROOT, _safe_id(pid)]
					if FileAccess.file_exists(old_fimg):
						DirAccess.remove_absolute(ProjectSettings.globalize_path(old_fimg))

		if ok_valid:
			if _write_bytes_safe(dest, body):
				var rec: Dictionary = (_installed.get(pid, {}) as Dictionary).duplicate()
				if is_thumb:
					rec["thumb_path"] = dest
					_thumb_tex_cache.erase(_safe_id(pid))
					rec["thumb_url"] = String(job.get("url", ""))
					_installed[pid] = rec
					_save_local_manifest()
					UiTheme.clear_dlc_thumb_cache(pid)
					dlc_updated.emit()
				else:
					rec["version"] = maxi(1, int(pkg.get("version", 1)))
					rec["sha256"] = String(pkg.get("sha256", "")).strip_edges().to_lower()
					rec["kind"] = kind
					rec["path"] = dest
					_installed[pid] = rec
					_save_local_manifest()
					last_debug_status = "DLC OK %s" % pid
					if kind == "pck":
						_mount_pck(pid, dest)
					elif kind == "map":
						MapLoader.clear_cache()
					package_installed.emit(pid, kind)
					dlc_updated.emit()
					_queue_track(pid)
			else:
				last_debug_status = "DLC ERR write %s" % pid
				dlc_updated.emit()
	elif not job.is_empty():
		var retries: int = int(job.get("retries", 0))
		last_debug_status = "DLC ERR dl %s r=%d c=%d b=%d" % [String(job.get("pkg_id", "")), result, code, body.size()]
		dlc_updated.emit()
		if retries < 2 and is_inside_tree():
			var retry_job: Dictionary = job.duplicate()
			retry_job["retries"] = retries + 1
			_dl_queue.append(retry_job)
			get_tree().create_timer(1.5).timeout.connect(_pump_downloads, CONNECT_ONE_SHOT)
			return
		_sync_failed += 1

	_sync_done += 1
	_pump_downloads()


func _queue_track(pkg_id: String) -> void:
	if pkg_id == "":
		return
	_track_queue.append(pkg_id)
	_pump_track()


func _pump_track() -> void:
	if _track_busy or _track_queue.is_empty() or _http_track == null:
		return
	var pid: String = String(_track_queue.pop_front())
	_track_busy = true
	var url: String = "%s/api/dlc" % api_base.rstrip("/")
	var hdrs: PackedStringArray = PackedStringArray(["Content-Type: application/json"])
	var payload: String = JSON.stringify({"action": "track", "id": pid})
	var err: int = _http_track.request(url, hdrs, HTTPClient.METHOD_POST, payload)
	if err != OK:
		_track_busy = false


func _on_track_done(_result: int, _code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_track_busy = false
	_pump_track()


# ---------------------------------------------------------------- API Publik (On-Demand / Lobi)
func get_packages() -> Array:
	return packages.duplicate(true)


func notify_unlock_changed() -> void:
	dlc_updated.emit()


func get_item_meta(pkg_id: String) -> Dictionary:
	var pkg: Dictionary = get_package(pkg_id)
	if pkg.is_empty():
		return {}
	var m: Variant = pkg.get("meta", null)
	if m is Dictionary:
		return (m as Dictionary).duplicate(true)
	var raw: String = String(pkg.get("meta_json", "")).strip_edges()
	if raw != "" and raw != "{}":
		var parsed: Variant = JSON.parse_string(raw)
		if parsed is Dictionary:
			return (parsed as Dictionary).duplicate(true)
	return {}

func get_gameplay_config() -> Dictionary:
	var m: Dictionary = get_item_meta("config_gameplay")
	var turn_t: float = clampf(float(m.get("turn_timeout_s", 20.0)), 8.0, 60.0)
	var hop_spd: float = clampf(float(m.get("pawn_hop_speed", 1.0)), 0.5, 2.5)
	var dice_spd: float = clampf(float(m.get("dice_roll_speed", 1.0)), 0.5, 2.5)
	var cam_fov: float = clampf(float(m.get("camera_fov", 42.0)), 34.0, 62.0)
	return {
		"turn_timeout_s": turn_t,
		"pawn_hop_speed": hop_spd,
		"dice_roll_speed": dice_spd,
		"camera_fov": cam_fov,
		"has_override": not m.is_empty(),
	}

const DEFAULT_RANK_REWARDS: Dictionary = {
	"Prajurit":   {"avatar": "av_01", "pawn": "classic_buddy", "flag": "classic",           "dice": "classic"},
	"Ksatria":    {"avatar": "av_12", "pawn": "ksatria_merah", "flag": "flag_komodo_flame", "dice": "royal_gold"},
	"Tumenggung": {"avatar": "av_22", "pawn": "samurai_api",   "flag": "flag_cyber_pulse",  "dice": "cyber_neon"},
	"Adipati":    {"avatar": "av_32", "pawn": "pion_mecha",    "flag": "flag_quantum_core", "dice": "quantum_core"},
	"Patih":      {"avatar": "av_42", "pawn": "kitsune_cyber", "flag": "flag_phoenix_crest","dice": "plasma_vortex"},
	"Raja":       {"avatar": "av_48", "pawn": "raja_dadu",     "flag": "royal_crown",       "dice": "omega_singularity"},
}

func get_rank_rewards_config() -> Dictionary:
	var m: Dictionary = get_item_meta("config_rank_rewards")
	var tiers_out: Dictionary = {}
	var srv_tiers: Dictionary = m.get("tiers", {}) as Dictionary if (m.get("tiers") is Dictionary) else {}
	for tkey in DEFAULT_RANK_REWARDS.keys():
		var base_row: Dictionary = (DEFAULT_RANK_REWARDS[tkey] as Dictionary).duplicate(true)
		if srv_tiers.has(tkey) and srv_tiers[tkey] is Dictionary:
			var srow: Dictionary = srv_tiers[tkey] as Dictionary
			for cat in ["avatar", "pawn", "flag", "dice"]:
				var val: String = String(srow.get(cat, "")).strip_edges()
				if val != "":
					base_row[cat] = val
		tiers_out[tkey] = base_row
	return {
		"enforce_rank_locks": bool(m.get("enforce_rank_locks", false)),
		"tiers": tiers_out,
		"has_override": not m.is_empty(),
	}

func get_rank_reward_for_tier(tier_key: String) -> Dictionary:
	var cfg: Dictionary = get_rank_rewards_config()
	var tiers: Dictionary = cfg.get("tiers", {}) as Dictionary
	if tiers.has(tier_key) and tiers[tier_key] is Dictionary:
		return (tiers[tier_key] as Dictionary).duplicate(true)
	return (DEFAULT_RANK_REWARDS["Prajurit"] as Dictionary).duplicate(true)

func get_rank_requirement_for_item(category: String, item_id: String) -> Dictionary:
	var cfg: Dictionary = get_rank_rewards_config()
	var enforce: bool = bool(cfg.get("enforce_rank_locks", false))
	var tiers: Dictionary = cfg.get("tiers", {}) as Dictionary
	var cat_lo: String = category.strip_edges().to_lower()
	var id_lo: String = item_id.strip_edges().to_lower()
	for tkey in ["Prajurit", "Ksatria", "Tumenggung", "Adipati", "Patih", "Raja"]:
		if tiers.has(tkey) and tiers[tkey] is Dictionary:
			var row: Dictionary = tiers[tkey] as Dictionary
			if String(row.get(cat_lo, "")).strip_edges().to_lower() == id_lo:
				return {"tier": tkey, "enforce": enforce}
	return {"tier": "", "enforce": false}

func get_package(pkg_id: String) -> Dictionary:
	var sid: String = _safe_id(pkg_id)
	for item in packages:
		if item is Dictionary and _safe_id(String((item as Dictionary).get("id", ""))) == sid:
			return item as Dictionary
	return {}


func _now_server_unix() -> int:
	return int(Time.get_unix_time_from_system()) + _server_time_offset


func _parse_iso_unix(raw: String) -> int:
	var s: String = raw.strip_edges()
	if s == "":
		return 0
	var clean: String = s.replace("Z", "")
	var plus_i: int = clean.find("+")
	if plus_i > 10:
		clean = clean.substr(0, plus_i)
	return int(Time.get_unix_time_from_datetime_string(clean))


func is_unlocked(pkg_id: String) -> bool:
	return bool(get_lock_info(pkg_id).get("unlocked", true))


func get_lock_info(pkg_id: String) -> Dictionary:
	var sid: String = _safe_id(pkg_id)
	var pkg: Dictionary = get_package(sid)
	if pkg.is_empty():
		return {"unlocked": true, "unlock_type": "free", "badge": "", "hint": "", "cost_vp": 0, "can_buy": false}
	var utype: String = String(pkg.get("unlock_type", "free")).strip_edges().to_lower()
	if utype == "" or utype == "free":
		return {"unlocked": true, "unlock_type": "free", "badge": "", "hint": "", "cost_vp": 0, "can_buy": false}
	var rc: Node = get_node_or_null("/root/RankingClient")
	var inv_key: String = "dlc_" + sid
	if rc != null and rc.has_method("is_cosmetic_owned") and bool(rc.call("is_cosmetic_owned", inv_key)):
		return {"unlocked": true, "unlock_type": utype, "badge": "", "hint": "", "cost_vp": 0, "can_buy": false}
	if utype == "shop":
		var cost: int = maxi(0, int(pkg.get("cost_vp", 0)))
		if cost <= 0:
			return {"unlocked": true, "unlock_type": "shop", "badge": "", "hint": "", "cost_vp": 0, "can_buy": false}
		return {
			"unlocked": false,
			"unlock_type": "shop",
			"badge": "🔒 %d VP" % cost,
			"hint": "Beli DLC ini seharga %d VP untuk membuka!" % cost,
			"cost_vp": cost,
			"can_buy": true,
		}
	if utype == "timed":
		var now_u: int = _now_server_unix()
		var s_u: int = _parse_iso_unix(String(pkg.get("starts_at", "")))
		var e_u: int = _parse_iso_unix(String(pkg.get("ends_at", "")))
		var started: bool = (s_u <= 0 or now_u >= s_u)
		var ended: bool = (e_u > 0 and now_u > e_u)
		if started and not ended:
			var rem_txt: String = "⏱ EVENT"
			if e_u > now_u:
				var rem_h: int = maxi(1, int((e_u - now_u) / 3600))
				rem_txt = "⏱ %dh" % rem_h if rem_h < 48 else ("⏱ %dd" % int(rem_h / 24))
			return {"unlocked": true, "unlock_type": "timed", "badge": rem_txt, "hint": "", "cost_vp": 0, "can_buy": false}
		var msg_t: String = "Event DLC belum dimulai" if not started else "Event DLC sudah berakhir"
		return {"unlocked": false, "unlock_type": "timed", "badge": "🔒 EVENT", "hint": msg_t, "cost_vp": 0, "can_buy": false}
	if utype == "battlepass":
		var req_lv: int = maxi(1, int(pkg.get("unlock_param", "1")))
		var cur_lv: int = int(rc.call("get_player_level")) if (rc != null and rc.has_method("get_player_level")) else 1
		if cur_lv >= req_lv:
			return {"unlocked": true, "unlock_type": "battlepass", "badge": "", "hint": "", "cost_vp": 0, "can_buy": false}
		return {
			"unlocked": false,
			"unlock_type": "battlepass",
			"badge": "🔒 Lv.%d" % req_lv,
			"hint": "Capai Battle Pass Lv.%d untuk membuka (sekarang Lv.%d)" % [req_lv, cur_lv],
			"cost_vp": 0,
			"can_buy": false,
		}
	if utype == "mission":
		return {
			"unlocked": false,
			"unlock_type": "mission",
			"badge": "🔒 GIFT MISI",
			"hint": "Selesaikan & klaim Misi Harian untuk hadiah DLC ini!",
			"cost_vp": 0,
			"can_buy": false,
		}
	if utype == "rank":
		var req_rp: int = maxi(1, int(pkg.get("unlock_param", "100")))
		var cur_rp: int = int(rc.get("rank_points")) if (rc != null and "rank_points" in rc) else 0
		if cur_rp >= req_rp:
			return {"unlocked": true, "unlock_type": "rank", "badge": "", "hint": "", "cost_vp": 0, "can_buy": false}
		return {
			"unlocked": false,
			"unlock_type": "rank",
			"badge": "🔒 %d PTS" % req_rp,
			"hint": "Capai %d PTS di Rank untuk membuka hadiah DLC ini (sekarang %d PTS)" % [req_rp, cur_rp],
			"cost_vp": 0,
			"can_buy": false,
		}
	return {"unlocked": true, "unlock_type": "free", "badge": "", "hint": "", "cost_vp": 0, "can_buy": false}


func is_installed(pkg_id: String) -> bool:
	var sid: String = _safe_id(pkg_id)
	if not _installed.has(sid):
		return false
	var rec: Dictionary = _installed[sid] as Dictionary
	var p: String = String(rec.get("path", ""))
	return p != "" and FileAccess.file_exists(p)


func download_package(pkg_id: String) -> bool:
	var sid: String = _safe_id(pkg_id)
	for item in packages:
		if item is Dictionary and _safe_id(String((item as Dictionary).get("id", ""))) == sid:
			var queued: bool = _enqueue_pkg_if_needed(item as Dictionary, true)
			if queued:
				_sync_total += 1
				_pump_downloads()
			return queued
	return false


func _prune_removed_packages() -> void:
	var active_ids: Dictionary = {}
	for item in packages:
		if item is Dictionary:
			var pd: Dictionary = item as Dictionary
			if int(pd.get("active", 1)) == 1:
				var sid: String = _safe_id(String(pd.get("id", "")))
				if sid != "":
					active_ids[sid] = true
	var stale_ids: Array[String] = []
	for k in _installed.keys():
		var sid: String = String(k)
		if not active_ids.has(sid):
			stale_ids.append(sid)
	if stale_ids.is_empty():
		return
	var cleared_map: bool = false
	for sid in stale_ids:
		var rec: Dictionary = _installed[sid] as Dictionary
		var fp: String = String(rec.get("path", ""))
		var tp: String = String(rec.get("thumb_path", ""))
		if fp != "" and FileAccess.file_exists(fp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(fp))
		if tp != "" and FileAccess.file_exists(tp):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tp))
		if String(rec.get("kind", "")) == "map":
			cleared_map = true
			UiTheme.clear_dlc_thumb_cache(sid)
		_installed.erase(sid)
	if cleared_map:
		MapLoader.clear_cache()
	dlc_updated.emit()


func remove_package(pkg_id: String) -> bool:
	var sid: String = _safe_id(pkg_id)
	if not _installed.has(sid):
		return false
	var rec: Dictionary = _installed[sid] as Dictionary
	var p: String = String(rec.get("path", ""))
	var tp: String = String(rec.get("thumb_path", ""))
	var kind: String = String(rec.get("kind", ""))
	if p != "" and FileAccess.file_exists(p):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if tp != "" and FileAccess.file_exists(tp):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tp))
	_installed.erase(sid)
	_save_local_manifest()
	if kind == "map":
		MapLoader.clear_cache()
		UiTheme.clear_dlc_thumb_cache(sid)
	dlc_updated.emit()
	return true


# ---------------------------------------------------------------- Helper Progress Startup (LauncherScreen)
func is_startup_sync_done() -> bool:
	if not _sync_started:
		return true
	return _manifest_done and _dl_active.is_empty() and _dl_queue.is_empty()


func get_startup_sync_counts() -> Vector2i:
	if not _sync_started:
		return Vector2i(1, 1)
	var tot: int = maxi(1, _sync_total)
	return Vector2i(mini(_sync_done, tot), tot)


func get_startup_sync_status_text() -> String:
	if not _sync_started:
		return ""
	if not _manifest_done:
		return "Mengecek paket DLC..."
	if not _dl_active.is_empty():
		var pkg: Dictionary = _dl_active.get("pkg", {}) as Dictionary
		var ttl: String = String(pkg.get("title", _dl_active.get("pkg_id", "DLC")))
		if bool(_dl_active.get("is_thumb", false)):
			return "Mengunduh pratinjau DLC: %s..." % ttl
		return "Mengunduh DLC: %s..." % ttl
	if not _dl_queue.is_empty():
		return "Menyinkronkan paket DLC..."
	return "DLC lokal siap"

# ---------------------------------------------------------------- Helper DLC Backsound (kind == "bgm")
func list_bgm_packages() -> Array:
	var out: Array = []
	for item in packages:
		if not (item is Dictionary):
			continue
		var d: Dictionary = item as Dictionary
		if String(d.get("kind", "")).strip_edges().to_lower() != "bgm":
			continue
		var pid: String = _safe_id(String(d.get("id", "")))
		if pid == "":
			continue
		var li: Dictionary = get_lock_info(pid)
		out.append({
			"id": pid,
			"title": String(d.get("title", pid)),
			"description": String(d.get("description", "")),
			"installed": is_installed(pid),
			"path": get_bgm_path(pid),
			"unlocked": bool(li.get("unlocked", true)),
			"lock": li,
		})
	return out


func get_bgm_path(pkg_id: String) -> String:
	var sid: String = _safe_id(pkg_id)
	if not _installed.has(sid):
		return ""
	var rec: Dictionary = _installed[sid] as Dictionary
	if String(rec.get("kind", "")).strip_edges().to_lower() != "bgm":
		return ""
	var p: String = String(rec.get("path", ""))
	if p != "" and FileAccess.file_exists(p):
		return p
	return ""

func get_installed_path(pkg_id: String) -> String:
	var rec: Variant = _installed.get(pkg_id, null)
	if rec is Dictionary:
		return String((rec as Dictionary).get("path", ""))
	return ""

func get_thumb_path(pkg_id: String) -> String:
	var rec: Variant = _installed.get(pkg_id, null)
	if rec is Dictionary:
		return String((rec as Dictionary).get("thumb_path", ""))
	return ""

func get_thumb_texture(pkg_id: String) -> Texture2D:
	var sid: String = _safe_id(pkg_id)
	if sid == "":
		return null
	if _thumb_tex_cache.has(sid):
		var cached: Variant = _thumb_tex_cache[sid]
		if cached is Texture2D:
			return cached as Texture2D
	var p: String = get_thumb_path(pkg_id)
	if p == "" or not FileAccess.file_exists(p):
		p = _thumb_path_for(sid)
	if p == "" or not FileAccess.file_exists(p):
		return null
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return null
	var buf: PackedByteArray = f.get_buffer(f.get_length())
	f.close()
	if buf.size() < 8:
		return null
	var img := Image.new()
	var err: int = ERR_FILE_UNRECOGNIZED
	if buf[0] == 0x89 and buf[1] == 0x50 and buf[2] == 0x4E and buf[3] == 0x47:
		err = img.load_png_from_buffer(buf)
	elif buf[0] == 0xFF and buf[1] == 0xD8:
		err = img.load_jpg_from_buffer(buf)
	elif buf.size() >= 12 and buf[0] == 0x52 and buf[1] == 0x49 and buf[2] == 0x46 and buf[3] == 0x46 and buf[8] == 0x57 and buf[9] == 0x45 and buf[10] == 0x42 and buf[11] == 0x50:
		err = img.load_webp_from_buffer(buf)
	if err != OK:
		return null
	var tex: Texture2D = ImageTexture.create_from_image(img)
	_thumb_tex_cache[sid] = tex
	return tex

static func _is_core_pawn_id(pid: String) -> bool:
	var target: String = pid.strip_edges()
	if target == "":
		return false
	return FileAccess.file_exists("res://assets/pawns/%s.glb" % target) or ResourceLoader.exists("res://assets/pawns/%s.glb" % target)
