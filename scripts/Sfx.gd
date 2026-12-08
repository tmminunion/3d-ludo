extends Node

signal bgm_track_changed(bgm_id: String, title: String)
signal bgm_volume_changed(vol: float)

var muted: bool = false
var bgm_muted: bool = false
var bgm_volume: float = 0.45 # 0.0..1.0 (default 45% agar musik nyaman di bawah SFX)

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _bgm_player: AudioStreamPlayer
var _bgm_stream: AudioStreamWAV
var _lobby_player: AudioStreamPlayer
var _lobby_stream: AudioStream
var _ludo_player: AudioStreamPlayer
var _ludo_stream: AudioStream
var active_bgm_id: String = "default"
var bgm_mode: String = "map" # "map" (ikuti BGM bawaan map) | "playlist" (putar koleksi playlist pemain)
var bgm_playlist: Array = [] # Array[String] daftar bgm_id pilihan pemain
var _playlist_idx: int = 0
var _pending_bgm_id: String = ""
var _active_map_bgm_id: String = ""
var _pending_map_bgm_id: String = ""
var _map_bgm_queue: Array = [] # Array[String] lagu utama + lagu kedua tema Ludo per map
var _map_bgm_idx: int = 0
var _ludo_bgm_wanted: bool = false
var _lobby_bgm_wanted: bool = false
var _next_idx: int = 0

const CFG_PATH: String = "user://settings.cfg"
const SAMPLE_RATE: int = 22050
const POOL_SIZE: int = 10
const BGM_MAX_DB: float = -10.0
const RETRO_BGM_MAX_DB: float = -12.0

func _ready() -> void:
	_load_audio_settings()
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)

	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.volume_db = -14.0
	add_child(_bgm_player)

	_generate_all_sfx()
	_bgm_stream = _make_retro_bgm()
	_bgm_player.stream = _bgm_stream

	_lobby_player = AudioStreamPlayer.new()
	_lobby_player.volume_db = -12.0
	_lobby_player.finished.connect(_on_lobby_finished)
	add_child(_lobby_player)
	_lobby_stream = _load_lobby_music()
	if _lobby_stream != null:
		_lobby_player.stream = _lobby_stream

	_ludo_player = AudioStreamPlayer.new()
	_ludo_player.volume_db = -12.0 # ~50% kebisingan agar tetap nyaman di bawah SFX langkah & kill
	_ludo_player.finished.connect(_on_ludo_finished)
	add_child(_ludo_player)
	_ludo_stream = _load_ludo_music()
	if _ludo_stream != null:
		_ludo_player.stream = _ludo_stream
	_apply_bgm_volume()

	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and dlc.has_signal("dlc_updated"):
		dlc.connect("dlc_updated", _on_dlc_bgm_updated)
	if active_bgm_id != "default":
		call_deferred("set_active_bgm", active_bgm_id)

func _generate_all_sfx() -> void:
	_streams["pistol"] = _make_sweep(0.11, 780.0, 220.0, 0.25, 0.55)
	_streams["bazooka"] = _make_sweep(0.26, 260.0, 55.0, 0.65, 0.72)
	_streams["tank"] = _make_sweep(0.32, 190.0, 42.0, 0.78, 0.85)
	_streams["explosion"] = _make_explosion(0.45)
	_streams["hit"] = _make_sweep(0.09, 320.0, 110.0, 0.4, 0.45)
	_streams["pickup"] = _make_arpeggio([440.0, 620.0], 0.055, 0.45)
	_streams["drop"] = _make_sweep(0.10, 240.0, 95.0, 0.25, 0.45)
	_streams["build"] = _make_arpeggio([392.0, 523.25, 659.25, 783.99], 0.065, 0.55)
	_streams["tank_build"] = _make_arpeggio([261.63, 329.63, 392.0, 523.25, 659.25], 0.075, 0.65)
	_streams["switch"] = _make_arpeggio([520.0, 740.0], 0.04, 0.35)
	_streams["victory"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5], 0.11, 0.6)
	_streams["defeat"] = _make_arpeggio([392.0, 349.23, 311.13, 261.63], 0.14, 0.6)
	_streams["ludo_step"] = _make_arpeggio([523.25, 659.25], 0.036, 0.44)
	_streams["ludo_kill"] = _make_arpeggio([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.062, 0.68)
	_streams["ludo_dice_roll"] = _make_dice_rattle()
	_streams["ludo_dice_bounce"] = _make_dice_tap()

func play_sfx(sfx_name: String, volume_offset_db: float = 0.0) -> void:
	play(sfx_name, volume_offset_db)

func play(sfx_name: String, volume_offset_db: float = 0.0) -> void:
	if muted:
		return
	if not _streams.has(sfx_name):
		return
	var p: AudioStreamPlayer = _players[_next_idx]
	_next_idx = (_next_idx + 1) % _players.size()
	p.stream = _streams[sfx_name]
	p.volume_db = -6.0 + volume_offset_db
	p.pitch_scale = randf_range(0.95, 1.06)
	p.play()

func _load_lobby_music() -> AudioStream:
	var paths: Array = [
		"res://assets/audio/lobby_theme.mp3",
		"res://assets/audio/lobby_theme.ogg",
	]
	for p in paths:
		if ResourceLoader.exists(p):
			var res: Resource = load(p)
			if res is AudioStream:
				var st: AudioStream = res as AudioStream
				if st is AudioStreamMP3:
					(st as AudioStreamMP3).loop = true
				return st
	return null

func _load_lobby_classic_music() -> AudioStream:
	var paths: Array = [
		"res://assets/audio/lobby_classic.mp3",
		"res://assets/audio/lobby_classic.ogg",
	]
	for p in paths:
		if ResourceLoader.exists(p):
			var res: Resource = load(p)
			if res is AudioStream:
				var st: AudioStream = res as AudioStream
				if st is AudioStreamMP3:
					(st as AudioStreamMP3).loop = true
				return st
	return null

func _load_ludo_music() -> AudioStream:
	var paths: Array = [
		"res://assets/audio/ludo_theme.mp3",
		"res://assets/audio/ludo_theme.ogg",
	]
	for p in paths:
		if ResourceLoader.exists(p):
			var res: Resource = load(p)
			if res is AudioStream:
				var st: AudioStream = res as AudioStream
				if st is AudioStreamMP3:
					(st as AudioStreamMP3).loop = true
				return st
	return null

func _on_lobby_finished() -> void:
	if bgm_muted or _lobby_player == null:
		return
	if bgm_mode == "playlist" and bgm_playlist.size() > 1:
		play_next_playlist_track()
		return
	if _lobby_player.stream != null:
		_lobby_player.play()

func _on_ludo_finished() -> void:
	if bgm_muted or not _ludo_bgm_wanted or _ludo_player == null:
		return
	if bgm_mode == "playlist" and bgm_playlist.size() > 1:
		play_next_playlist_track()
		return
	if bgm_mode == "map" and _map_bgm_queue.size() > 1:
		_play_next_map_bgm()
		return
	if _ludo_player.stream != null:
		_ludo_player.play()

func _play_next_map_bgm() -> void:
	if _map_bgm_queue.size() <= 1:
		return
	var dlc: Node = get_node_or_null("/root/DlcManager")
	for step in range(1, _map_bgm_queue.size() + 1):
		var ni: int = (_map_bgm_idx + step) % _map_bgm_queue.size()
		var nid: String = String(_map_bgm_queue[ni])
		if _apply_map_bgm_pkg(nid):
			_map_bgm_idx = ni
			return
		elif dlc != null and dlc.has_method("download_package"):
			dlc.call("download_package", nid)
	if _ludo_player != null and _ludo_player.stream != null:
		_ludo_player.play()

func set_ludo_bgm_active(active: bool) -> void:
	_ludo_bgm_wanted = active
	if _ludo_player == null:
		return
	if active:
		set_lobby_bgm_active(false)
		set_bgm_active(false)
		if _ludo_stream == null:
			_ludo_stream = _load_ludo_music()
			if _ludo_stream != null:
				_ludo_player.stream = _ludo_stream
	if active and not bgm_muted and _ludo_player.stream != null:
		if not _ludo_player.playing:
			_ludo_player.play()
	else:
		if _ludo_player.playing:
			_ludo_player.stop()

func set_lobby_bgm_active(active: bool) -> void:
	_lobby_bgm_wanted = active
	if _lobby_player == null:
		return
	if active:
		_ludo_bgm_wanted = false
		if _ludo_player != null and _ludo_player.playing:
			_ludo_player.stop()
	if _lobby_stream == null:
		_lobby_stream = _load_lobby_music()
		if _lobby_stream != null:
			_lobby_player.stream = _lobby_stream
	if active and not bgm_muted and _lobby_player.stream != null:
		if not _lobby_player.playing:
			_lobby_player.play()
	else:
		if _lobby_player.playing:
			_lobby_player.stop()

func set_bgm_active(active: bool) -> void:
	if _bgm_player == null:
		return
	if active:
		set_lobby_bgm_active(false)
		_ludo_bgm_wanted = false
		if _ludo_player != null and _ludo_player.playing:
			_ludo_player.stop()
	if active and not bgm_muted:
		if not _bgm_player.playing:
			_bgm_player.play()
	else:
		if _bgm_player.playing:
			_bgm_player.stop()

func _load_audio_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) == OK:
		muted = bool(cfg.get_value("audio", "sfx_muted", false))
		bgm_muted = bool(cfg.get_value("audio", "bgm_muted", false))
		bgm_volume = clampf(float(cfg.get_value("audio", "bgm_volume", 0.45)), 0.0, 1.0)
		active_bgm_id = String(cfg.get_value("audio", "bgm_id", "default")).strip_edges()
		if active_bgm_id == "":
			active_bgm_id = "default"
		var m_val: String = String(cfg.get_value("audio", "bgm_mode", "map")).strip_edges().to_lower()
		bgm_mode = "playlist" if m_val == "playlist" else "map"
		var raw_pl: Variant = cfg.get_value("audio", "bgm_playlist", [])
		bgm_playlist = []
		if raw_pl is Array:
			for it in (raw_pl as Array):
				var sid: String = String(it).strip_edges()
				if sid != "" and not bgm_playlist.has(sid):
					bgm_playlist.append(sid)

func _save_audio_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CFG_PATH)
	cfg.set_value("audio", "sfx_muted", muted)
	cfg.set_value("audio", "bgm_muted", bgm_muted)
	cfg.set_value("audio", "bgm_volume", bgm_volume)
	cfg.set_value("audio", "bgm_id", active_bgm_id)
	cfg.set_value("audio", "bgm_mode", bgm_mode)
	cfg.set_value("audio", "bgm_playlist", bgm_playlist)
	cfg.save(CFG_PATH)

func _on_dlc_bgm_updated() -> void:
	if _pending_map_bgm_id != "" and _ludo_bgm_wanted:
		var try_map: String = _pending_map_bgm_id
		if _apply_map_bgm_pkg(try_map):
			_pending_map_bgm_id = ""
			return
	if _pending_bgm_id != "":
		var try_id: String = _pending_bgm_id
		if set_active_bgm(try_id):
			_pending_bgm_id = ""
	elif active_bgm_id != "default":
		set_active_bgm(active_bgm_id)

func _apply_map_bgm_pkg(pkg_id: String) -> bool:
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc == null or not dlc.has_method("get_bgm_path"):
		return false
	var fpath: String = String(dlc.call("get_bgm_path", pkg_id))
	if fpath == "":
		return false
	var st: AudioStream = _load_runtime_bgm_file(fpath)
	if st == null:
		return false
	_active_map_bgm_id = pkg_id
	_apply_stream_loop_mode(st, _map_bgm_queue.size() <= 1)
	_ludo_stream = st
	if _ludo_player != null:
		_ludo_player.stream = st
		if _ludo_bgm_wanted and not bgm_muted:
			_ludo_player.play()
	bgm_track_changed.emit(pkg_id, get_active_bgm_title())
	return true

func set_ludo_map_bgm(board_id: String) -> void:
	if bgm_mode == "playlist" and not bgm_playlist.is_empty():
		_active_map_bgm_id = ""
		_pending_map_bgm_id = ""
		_ludo_bgm_wanted = true
		if not _play_playlist_current():
			_ludo_stream = _load_ludo_music()
			if _ludo_player != null and _ludo_stream != null:
				_ludo_player.stream = _ludo_stream
		set_ludo_bgm_active(true)
		return
	var bid: String = board_id.strip_edges().to_lower()
	_active_map_bgm_id = ""
	_pending_map_bgm_id = ""
	_map_bgm_queue = []
	_map_bgm_idx = 0
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if bid != "" and dlc != null and dlc.has_method("get_package"):
		# 1) Cek override live dari 3D Ludo Studio (meta_json.bgm_id pada board_<id> atau <id>)
		var pkg_id: String = ""
		if dlc.has_method("get_item_meta"):
			for mkey in ["board_" + bid, bid]:
				var meta: Dictionary = dlc.call("get_item_meta", mkey) as Dictionary
				var ov_bgm: String = String(meta.get("bgm_id", "")).strip_edges().to_lower()
				if ov_bgm != "":
					pkg_id = ov_bgm
					break
		# Jika Studio menyetel "default", langsung pakai musik bawaan
		if pkg_id == "default":
			_ludo_stream = _load_ludo_music()
			if _ludo_player != null and _ludo_stream != null:
				_ludo_player.stream = _ludo_stream
			set_ludo_bgm_active(true)
			return
		# 2) Default konvensi per-map: bgm_<board_id> (Chrono Cross) + bgm_<board_id>_ludo (Tema Ludo Ceria)
		if pkg_id == "":
			pkg_id = "bgm_" + bid
		var sec_id: String = "bgm_" + bid + "_ludo"
		var pkg: Dictionary = dlc.call("get_package", pkg_id) as Dictionary
		var sec_pkg: Dictionary = dlc.call("get_package", sec_id) as Dictionary
		if not pkg.is_empty():
			_map_bgm_queue.append(pkg_id)
		if not sec_pkg.is_empty() and sec_id != pkg_id:
			_map_bgm_queue.append(sec_id)
		if not _map_bgm_queue.is_empty():
			# Prefetch lagu kedua di latar belakang agar transisi mulus saat lagu utama selesai
			if _map_bgm_queue.size() > 1 and dlc.has_method("get_bgm_path") and dlc.has_method("download_package"):
				var sec_path: String = String(dlc.call("get_bgm_path", String(_map_bgm_queue[1])))
				if sec_path == "":
					dlc.call("download_package", String(_map_bgm_queue[1]))
			var first_id: String = String(_map_bgm_queue[0])
			if _apply_map_bgm_pkg(first_id):
				_map_bgm_idx = 0
				set_ludo_bgm_active(true)
				return
			# Jika lagu pertama belum terunduh tapi lagu kedua sudah siap, putar lagu kedua dulu
			if _map_bgm_queue.size() > 1 and _apply_map_bgm_pkg(String(_map_bgm_queue[1])):
				_map_bgm_idx = 1
				set_ludo_bgm_active(true)
				return
			# Unduh on-demand di latar belakang, sementara putar musik default
			_pending_map_bgm_id = first_id
			if dlc.has_method("download_package"):
				dlc.call("download_package", first_id)
	# Fallback ke musik pertandingan default
	_ludo_stream = _load_ludo_music()
	if _ludo_player != null and _ludo_stream != null:
		_ludo_player.stream = _ludo_stream
	set_ludo_bgm_active(true)

func _load_runtime_bgm_file(file_path: String) -> AudioStream:
	if file_path == "" or not FileAccess.file_exists(file_path):
		return null
	var low: String = file_path.to_lower()
	if low.ends_with(".ogg"):
		var ogg := AudioStreamOggVorbis.load_from_file(file_path)
		if ogg != null:
			ogg.loop = true
			return ogg
		return null
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(file_path)
	if bytes.is_empty():
		return null
	var mp3 := AudioStreamMP3.new()
	mp3.data = bytes
	mp3.loop = true
	return mp3

func _apply_stream_loop_mode(st: AudioStream, should_loop: bool) -> void:
	if st == null:
		return
	if st is AudioStreamMP3:
		(st as AudioStreamMP3).loop = should_loop
	elif st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = should_loop

func _should_loop_current_stream() -> bool:
	return not (bgm_mode == "playlist" and bgm_playlist.size() > 1)

func get_bgm_mode() -> String:
	return bgm_mode

func set_bgm_mode(mode: String) -> void:
	var clean: String = "playlist" if mode.strip_edges().to_lower() == "playlist" else "map"
	if clean == "playlist" and bgm_playlist.is_empty():
		bgm_playlist.append(active_bgm_id if active_bgm_id != "" else "default")
	bgm_mode = clean
	_save_audio_settings()
	var loop_now: bool = _should_loop_current_stream()
	_apply_stream_loop_mode(_lobby_stream, loop_now)
	_apply_stream_loop_mode(_ludo_stream, loop_now)
	if bgm_mode == "playlist" and not bgm_playlist.is_empty():
		if not bgm_playlist.has(active_bgm_id):
			_playlist_idx = 0
			_play_playlist_current()
		else:
			_playlist_idx = bgm_playlist.find(active_bgm_id)

func get_bgm_playlist() -> Array:
	return bgm_playlist.duplicate()

func is_in_playlist(bgm_id: String) -> bool:
	return bgm_playlist.has(bgm_id.strip_edges())

func toggle_playlist_track(bgm_id: String) -> bool:
	var clean: String = bgm_id.strip_edges()
	if clean == "":
		return false
	var added: bool = false
	if bgm_playlist.has(clean):
		bgm_playlist.erase(clean)
		added = false
		if bgm_playlist.is_empty() and bgm_mode == "playlist":
			bgm_mode = "map"
	else:
		bgm_playlist.append(clean)
		added = true
		var dlc: Node = get_node_or_null("/root/DlcManager")
		if clean != "default" and clean != "lobby_classic" and dlc != null and dlc.has_method("get_bgm_path"):
			if String(dlc.call("get_bgm_path", clean)) == "" and dlc.has_method("download_package"):
				dlc.call("download_package", clean)
	_save_audio_settings()
	var loop_now: bool = _should_loop_current_stream()
	_apply_stream_loop_mode(_lobby_stream, loop_now)
	_apply_stream_loop_mode(_ludo_stream, loop_now)
	return added

func _play_playlist_current() -> bool:
	if bgm_playlist.is_empty():
		return false
	_playlist_idx = posmod(_playlist_idx, bgm_playlist.size())
	var tid: String = String(bgm_playlist[_playlist_idx])
	return set_active_bgm(tid)

func get_gameplay_playlist_items() -> Array:
	var all_items: Array = list_available_bgms()
	var title_by_id: Dictionary = {}
	var unlocked_items: Array = []
	for item in all_items:
		if item is Dictionary:
			var d: Dictionary = item as Dictionary
			var iid: String = String(d.get("id", "")).strip_edges()
			var ititle: String = String(d.get("title", iid))
			if iid != "":
				title_by_id[iid] = ititle
				if bool(d.get("unlocked", false)):
					unlocked_items.append({"id": iid, "title": ititle, "in_playlist": bgm_playlist.has(iid)})
	if not bgm_playlist.is_empty():
		var out: Array = []
		for raw_id in bgm_playlist:
			var sid: String = String(raw_id).strip_edges()
			if sid != "":
				out.append({
					"id": sid,
					"title": String(title_by_id.get(sid, sid)),
					"in_playlist": true,
				})
		if not out.is_empty():
			return out
	return unlocked_items

func _step_playlist_track(delta: int) -> Dictionary:
	var pool: Array = get_gameplay_playlist_items()
	if pool.is_empty():
		return {"changed": false, "title": get_active_bgm_title(), "downloading": false}
	var cur_id: String = _active_map_bgm_id if (bgm_mode == "map" and _active_map_bgm_id != "") else active_bgm_id
	var cur_idx: int = -1
	for i in range(pool.size()):
		if String((pool[i] as Dictionary).get("id", "")) == cur_id:
			cur_idx = i
			break
	if cur_idx < 0:
		cur_idx = posmod(_playlist_idx, pool.size())
	var next_idx: int = posmod(cur_idx + delta, pool.size())
	_playlist_idx = next_idx
	var nid: String = String((pool[next_idx] as Dictionary).get("id", ""))
	if bgm_mode != "playlist":
		bgm_mode = "playlist"
		if bgm_playlist.is_empty():
			for it in pool:
				var sid: String = String((it as Dictionary).get("id", ""))
				if sid != "" and not bgm_playlist.has(sid):
					bgm_playlist.append(sid)
		_save_audio_settings()
	var ok: bool = set_active_bgm(nid)
	return {"changed": ok, "title": get_active_bgm_title(), "downloading": not ok}

func play_next_playlist_track() -> Dictionary:
	return _step_playlist_track(1)

func play_prev_playlist_track() -> Dictionary:
	return _step_playlist_track(-1)

func play_playlist_track_by_id(bgm_id: String) -> Dictionary:
	var clean: String = bgm_id.strip_edges()
	if clean == "":
		return {"changed": false, "title": get_active_bgm_title(), "downloading": false}
	if bgm_mode != "playlist":
		bgm_mode = "playlist"
	if not bgm_playlist.has(clean):
		bgm_playlist.append(clean)
	_playlist_idx = bgm_playlist.find(clean)
	_save_audio_settings()
	var ok: bool = set_active_bgm(clean)
	return {"changed": ok, "title": get_active_bgm_title(), "downloading": not ok}

func set_active_bgm(bgm_id: String) -> bool:
	var clean: String = bgm_id.strip_edges()
	if clean == "" or clean == "default":
		active_bgm_id = "default"
		_pending_bgm_id = ""
		_save_audio_settings()
		_lobby_stream = _load_lobby_music()
		_ludo_stream = _load_ludo_music()
		var lp_def: bool = _should_loop_current_stream()
		_apply_stream_loop_mode(_lobby_stream, lp_def)
		_apply_stream_loop_mode(_ludo_stream, lp_def)
		if _lobby_player != null:
			_lobby_player.stream = _lobby_stream
		if _ludo_player != null:
			_ludo_player.stream = _ludo_stream
		_restart_active_bgm()
		return true
	if clean == "lobby_classic":
		var st_cls: AudioStream = _load_lobby_classic_music()
		if st_cls == null:
			return false
		active_bgm_id = "lobby_classic"
		_pending_bgm_id = ""
		_save_audio_settings()
		_lobby_stream = st_cls
		_ludo_stream = st_cls
		_apply_stream_loop_mode(st_cls, _should_loop_current_stream())
		if _lobby_player != null:
			_lobby_player.stream = st_cls
		if _ludo_player != null:
			_ludo_player.stream = st_cls
		_restart_active_bgm()
		return true
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc == null or not dlc.has_method("get_bgm_path"):
		return false
	if dlc.has_method("is_unlocked") and not bool(dlc.call("is_unlocked", clean)):
		return false
	var fpath: String = String(dlc.call("get_bgm_path", clean))
	if fpath == "":
		_pending_bgm_id = clean
		if dlc.has_method("download_package"):
			dlc.call("download_package", clean)
		return false
	var st: AudioStream = _load_runtime_bgm_file(fpath)
	if st == null:
		return false
	active_bgm_id = clean
	_pending_bgm_id = ""
	_save_audio_settings()
	_lobby_stream = st
	_ludo_stream = st
	var loop_cur: bool = _should_loop_current_stream()
	_apply_stream_loop_mode(_lobby_stream, loop_cur)
	_apply_stream_loop_mode(_ludo_stream, loop_cur)
	if _lobby_player != null:
		_lobby_player.stream = st
	if _ludo_player != null:
		_ludo_player.stream = st
	_restart_active_bgm()
	return true

func _restart_active_bgm() -> void:
	bgm_track_changed.emit(active_bgm_id, get_active_bgm_title())
	if bgm_muted:
		return
	if _ludo_bgm_wanted and _ludo_player != null and _ludo_player.stream != null:
		_ludo_player.stop()
		_ludo_player.play()
	elif _lobby_bgm_wanted and _lobby_player != null and _lobby_player.stream != null:
		_lobby_player.stop()
		_lobby_player.play()

func list_available_bgms() -> Array:
	var out: Array = [
		{
			"id": "default",
			"title": "Sparkle (Lobby Baru)",
			"unlocked": true,
			"installed": true,
		},
		{
			"id": "lobby_classic",
			"title": "Klasik (Lobby Lama)",
			"unlocked": true,
			"installed": true,
		},
	]
	var dlc: Node = get_node_or_null("/root/DlcManager")
	if dlc != null and dlc.has_method("list_bgm_packages"):
		for item in (dlc.call("list_bgm_packages") as Array):
			if item is Dictionary:
				out.append(item)
	return out

func get_active_bgm_title() -> String:
	var lookup_id: String = _active_map_bgm_id if (bgm_mode == "map" and _active_map_bgm_id != "") else active_bgm_id
	for item in list_available_bgms():
		if item is Dictionary and String((item as Dictionary).get("id", "")) == lookup_id:
			return String((item as Dictionary).get("title", "Bawaan"))
	return "Bawaan (3D Ludo)"

func cycle_bgm() -> Dictionary:
	var items: Array = list_available_bgms()
	var unlocked_items: Array = []
	for it in items:
		if it is Dictionary and bool((it as Dictionary).get("unlocked", false)):
			unlocked_items.append(it)
	if unlocked_items.size() <= 1:
		return {"changed": false, "title": get_active_bgm_title(), "downloading": false}
	var cur_i: int = 0
	for i in range(unlocked_items.size()):
		if String((unlocked_items[i] as Dictionary).get("id", "")) == active_bgm_id:
			cur_i = i
			break
	var nxt: Dictionary = unlocked_items[(cur_i + 1) % unlocked_items.size()] as Dictionary
	var nid: String = String(nxt.get("id", "default"))
	var ntitle: String = String(nxt.get("title", nid))
	var ok: bool = set_active_bgm(nid)
	return {"changed": ok, "title": ntitle, "downloading": not ok}

func _apply_bgm_volume() -> void:
	var silent: bool = bgm_volume <= 0.001
	var db_off: float = linear_to_db(bgm_volume) if not silent else -80.0
	if _bgm_player != null:
		_bgm_player.volume_db = (RETRO_BGM_MAX_DB + db_off) if not silent else -80.0
	if _lobby_player != null:
		_lobby_player.volume_db = (BGM_MAX_DB + db_off) if not silent else -80.0
	if _ludo_player != null:
		_ludo_player.volume_db = (BGM_MAX_DB + db_off) if not silent else -80.0

func get_bgm_volume() -> float:
	return bgm_volume

func set_bgm_volume(v: float) -> void:
	bgm_volume = clampf(v, 0.0, 1.0)
	if bgm_volume > 0.001 and bgm_muted:
		bgm_muted = false
		if _ludo_bgm_wanted:
			set_ludo_bgm_active(true)
		elif _lobby_bgm_wanted:
			set_lobby_bgm_active(true)
	_apply_bgm_volume()
	_save_audio_settings()
	bgm_volume_changed.emit(bgm_volume)

func set_sfx_muted(v: bool) -> void:
	muted = v
	_save_audio_settings()

func toggle_sfx_mute() -> bool:
	set_sfx_muted(not muted)
	return muted

func set_bgm_muted(v: bool) -> void:
	bgm_muted = v
	_save_audio_settings()
	if _ludo_bgm_wanted:
		set_ludo_bgm_active(true)
	elif _lobby_bgm_wanted:
		set_lobby_bgm_active(true)
	else:
		if _ludo_player != null and _ludo_player.playing:
			_ludo_player.stop()
		if _lobby_player != null and _lobby_player.playing:
			_lobby_player.stop()
		if _bgm_player != null and _bgm_player.playing:
			_bgm_player.stop()

func toggle_bgm_mute_auto() -> bool:
	set_bgm_muted(not bgm_muted)
	return bgm_muted

func toggle_bgm_mute(match_active: bool) -> bool:
	bgm_muted = not bgm_muted
	_save_audio_settings()
	if match_active and _ludo_bgm_wanted:
		set_ludo_bgm_active(true)
	else:
		set_bgm_active(match_active)
		set_lobby_bgm_active(not match_active)
	return bgm_muted

func _make_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var n := samples.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in range(n):
		var s := clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes[i * 2] = s & 0xFF
		bytes[i * 2 + 1] = (s >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = n
	return wav

func _make_retro_bgm() -> AudioStreamWAV:
	# 32-step upbeat PS1/arcade loop at 136 BPM (~7.05 sec seamless loop)
	var step_sec: float = 60.0 / 136.0 / 2.0 # eighth note
	var step_samples: int = int(step_sec * SAMPLE_RATE)
	var lead_notes: Array = [
		523.25, 0.0, 659.25, 783.99, 659.25, 587.33, 523.25, 0.0,
		587.33, 0.0, 659.25, 783.99, 880.0, 783.99, 659.25, 0.0,
		698.46, 0.0, 880.0, 783.99, 659.25, 587.33, 523.25, 587.33,
		659.25, 783.99, 659.25, 587.33, 523.25, 0.0, 392.0, 0.0,
	]
	var bass_notes: Array = [
		130.81, 130.81, 196.0, 130.81, 130.81, 196.0, 130.81, 146.83,
		146.83, 146.83, 220.0, 146.83, 146.83, 220.0, 146.83, 164.81,
		174.61, 174.61, 261.63, 174.61, 164.81, 164.81, 246.94, 164.81,
		146.83, 196.0, 196.0, 146.83, 130.81, 130.81, 196.0, 130.81,
	]

	var total := step_samples * lead_notes.size()
	var buf := PackedFloat32Array()
	buf.resize(total)

	var lead_phase := 0.0
	var bass_phase := 0.0
	for step in range(lead_notes.size()):
		var lf: float = float(lead_notes[step])
		var bf: float = float(bass_notes[step])
		var has_kick := (step % 4 == 0)
		var has_hat := (step % 2 == 1)

		for j in range(step_samples):
			var lt := float(j) / float(max(step_samples - 1, 1))
			var sample := 0.0

			# Square-ish arcade lead
			if lf > 1.0:
				lead_phase += TAU * lf / float(SAMPLE_RATE)
				var env_l := pow(1.0 - lt, 0.65)
				var sq := 1.0 if sin(lead_phase) >= 0.0 else -1.0
				sample += (sq * 0.5 + sin(lead_phase) * 0.5) * env_l * 0.22

			# Punchy triangle/sine bass
			bass_phase += TAU * bf / float(SAMPLE_RATE)
			var env_b := 1.0 - lt * 0.45
			sample += sin(bass_phase) * env_b * 0.34

			# Light retro drum pulse
			if has_kick and lt < 0.35:
				var kt := lt / 0.35
				var kfreq := lerpf(130.0, 42.0, kt)
				sample += sin(TAU * kfreq * (lt * step_sec)) * (1.0 - kt) * 0.32
			elif has_hat and lt < 0.18:
				var ht := lt / 0.18
				sample += randf_range(-1.0, 1.0) * (1.0 - ht) * 0.08

			buf[step * step_samples + j] = clampf(sample, -0.95, 0.95)

	return _make_wav(buf, true)

func _make_sweep(duration: float, f_start: float, f_end: float, noise_mix: float, gain: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(max(count - 1, 1))
		var freq := lerpf(f_start, f_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var osc := 1.0 if sin(phase) >= 0.0 else -1.0
		var noise := randf_range(-1.0, 1.0)
		var env := pow(1.0 - t, 1.6)
		buf[i] = (osc * (1.0 - noise_mix) + noise * noise_mix) * env * gain
	return _make_wav(buf)

func _make_explosion(duration: float) -> AudioStreamWAV:
	var count := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var lp := 0.0
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(max(count - 1, 1))
		var raw_noise := randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw_noise, 0.16)
		var sub_freq := lerpf(110.0, 28.0, t)
		phase += TAU * sub_freq / float(SAMPLE_RATE)
		var env := pow(1.0 - t, 1.9)
		buf[i] = clampf((lp * 0.72 + sin(phase) * 0.45) * env * 0.95, -1.0, 1.0)
	return _make_wav(buf)

func _make_arpeggio(notes: Array, step_sec: float, gain: float) -> AudioStreamWAV:
	var step_samples := int(step_sec * SAMPLE_RATE)
	var total := step_samples * notes.size()
	var buf := PackedFloat32Array()
	buf.resize(total)
	for idx in range(notes.size()):
		var freq: float = float(notes[idx])
		var phase := 0.0
		for j in range(step_samples):
			var lt := float(j) / float(max(step_samples - 1, 1))
			phase += TAU * freq / float(SAMPLE_RATE)
			var env := (1.0 - lt * 0.55)
			var sample := (sin(phase) * 0.65 + (0.35 if sin(phase) >= 0.0 else -0.35)) * env * gain
			buf[idx * step_samples + j] = sample
	return _make_wav(buf)

func _make_dice_rattle() -> AudioStreamWAV:
	# 5 ketukan kocokan dadu kayu/akrilik cepat (0.34 dtk)
	var duration := 0.34
	var count := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	var hits := [
		[0.00, 1480.0, 0.62],
		[0.06, 1820.0, 0.74],
		[0.125, 1340.0, 0.68],
		[0.195, 1960.0, 0.80],
		[0.265, 1620.0, 0.72],
	]
	for h in hits:
		var start_i := int(float(h[0]) * SAMPLE_RATE)
		var base_f := float(h[1])
		var g := float(h[2])
		var hit_len := int(0.048 * SAMPLE_RATE)
		for j in range(hit_len):
			var idx := start_i + j
			if idx >= count:
				break
			var t := float(j) / float(max(hit_len - 1, 1))
			var env := pow(1.0 - t, 3.2)
			var tone := sin(TAU * base_f * (float(j) / float(SAMPLE_RATE))) * 0.58 + sin(TAU * (base_f * 1.47) * (float(j) / float(SAMPLE_RATE))) * 0.28
			var click := randf_range(-1.0, 1.0) * pow(1.0 - t, 5.0) * 0.55
			buf[idx] = clampf(buf[idx] + (tone + click) * env * g, -0.95, 0.95)
	return _make_wav(buf)

func _make_dice_tap() -> AudioStreamWAV:
	# Ketukan pantulan dadu di atas papan (0.055 dtk)
	var duration := 0.055
	var count := int(duration * SAMPLE_RATE)
	var buf := PackedFloat32Array()
	buf.resize(count)
	for i in range(count):
		var t := float(i) / float(max(count - 1, 1))
		var env := pow(1.0 - t, 3.6)
		var sec := float(i) / float(SAMPLE_RATE)
		var wood := sin(TAU * 1120.0 * sec) * 0.62 + sin(TAU * 1790.0 * sec) * 0.30
		var transient := randf_range(-1.0, 1.0) * pow(1.0 - t, 6.0) * 0.50
		buf[i] = clampf((wood + transient) * env * 0.78, -0.95, 0.95)
	return _make_wav(buf)
