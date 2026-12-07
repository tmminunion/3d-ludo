extends Node

## Wrapper terpusat Firebase Analytics (Android native via LudoFirebaseAnalytics)
## dan Google Analytics 4 (Web/HTML5 via gtag / JavaScriptBridge).
## Aman dipanggil di semua platform — otomatis no-op jika plugin belum terpasang.

const PLUGIN_NAME := "LudoFirebaseAnalytics"

var _android_fa: Object = null
var _is_web: bool = false


func _ready() -> void:
	_is_web = OS.has_feature("web")
	if OS.get_name() == "Android" and Engine.has_singleton(PLUGIN_NAME):
		_android_fa = Engine.get_singleton(PLUGIN_NAME)

	var channel := "desktop"
	if OS.get_name() == "Android":
		channel = "playstore"
	elif _is_web:
		channel = "html5"
	set_user_property("app_channel", channel)


func is_native_ready() -> bool:
	if _android_fa == null:
		return false
	if _android_fa.has_method("isAvailable"):
		return bool(_android_fa.call("isAvailable"))
	return true


func log_event(event_name: String, params: Dictionary = {}) -> void:
	var clean_name := _sanitize_name(event_name)
	if clean_name.is_empty():
		return
	var clean_params := _sanitize_params(params)

	if _android_fa != null:
		_android_fa.call("logEvent", clean_name, clean_params)
	elif _is_web:
		var js := "if (typeof gtag === 'function') { gtag('event', %s, %s); }" % [
			JSON.stringify(clean_name),
			JSON.stringify(clean_params),
		]
		JavaScriptBridge.eval(js)
	elif OS.is_debug_build():
		print("[Analytics] %s %s" % [clean_name, JSON.stringify(clean_params)])


func set_user_property(prop_name: String, value: String) -> void:
	var clean_prop := _sanitize_name(prop_name)
	if clean_prop.is_empty():
		return
	var clean_val := value.strip_edges().left(36)

	if _android_fa != null:
		_android_fa.call("setUserProperty", clean_prop, clean_val)
	elif _is_web:
		var js := "if (typeof gtag === 'function') { gtag('set', 'user_properties', { %s: %s }); }" % [
			JSON.stringify(clean_prop),
			JSON.stringify(clean_val),
		]
		JavaScriptBridge.eval(js)


func set_user_id(uid: String) -> void:
	var clean_uid := uid.strip_edges().left(64)
	if _android_fa != null:
		_android_fa.call("setUserId", clean_uid)
	elif _is_web and not clean_uid.is_empty():
		var js := "if (typeof gtag === 'function') { gtag('set', { 'user_id': %s }); }" % [
			JSON.stringify(clean_uid),
		]
		JavaScriptBridge.eval(js)


func _sanitize_name(raw: String) -> String:
	var s := raw.strip_edges().to_lower()
	var out := ""
	for i in range(s.length()):
		var ch := s[i]
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == "_":
			out += ch
		elif ch == "-" or ch == " ":
			out += "_"
	return out.left(40)


func _sanitize_params(params: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var count := 0
	for k in params.keys():
		if count >= 25:
			break
		var key_s := _sanitize_name(String(k))
		if key_s.is_empty():
			continue
		var v: Variant = params[k]
		if v == null:
			continue
		if v is String:
			out[key_s] = String(v).left(100)
		elif v is int or v is float:
			out[key_s] = v
		elif v is bool:
			out[key_s] = 1 if bool(v) else 0
		else:
			out[key_s] = String(v).left(100)
		count += 1
	return out
