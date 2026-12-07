extends Node

## Wrapper terpusat Firebase Analytics & Firebase Cloud Messaging (FCM)
## untuk Android native via LudoFirebaseAnalytics, serta Google Analytics 4 (Web/HTML5 via gtag).
## Aman dipanggil di semua platform — otomatis no-op jika plugin belum terpasang.

const PLUGIN_NAME := "LudoFirebaseAnalytics"
const DEFAULT_FCM_TOPIC := "all_players"

signal fcm_token_received(token: String)
signal fcm_message_received(title: String, body: String, data: Dictionary)
signal fcm_topic_result(topic: String, subscribed: bool, success: bool)
signal notification_permission_result(granted: bool)

var _android_fa: Object = null
var _is_web: bool = false
var fcm_token: String = ""
var _notif_prompted: bool = false


func _ready() -> void:
	_is_web = OS.has_feature("web")
	if OS.get_name() == "Android" and Engine.has_singleton(PLUGIN_NAME):
		_android_fa = Engine.get_singleton(PLUGIN_NAME)
		_connect_android_fcm_signals()
		request_fcm_token()
		subscribe_topic(DEFAULT_FCM_TOPIC)

	var channel := "desktop"
	if OS.get_name() == "Android":
		channel = "playstore"
	elif _is_web:
		channel = "html5"
	set_user_property("app_channel", channel)


func _connect_android_fcm_signals() -> void:
	if _android_fa == null:
		return
	if _android_fa.has_signal("fcm_token_received"):
		_android_fa.connect("fcm_token_received", Callable(self, "_on_android_fcm_token"))
	if _android_fa.has_signal("fcm_message_received"):
		_android_fa.connect("fcm_message_received", Callable(self, "_on_android_fcm_message"))
	if _android_fa.has_signal("fcm_topic_result"):
		_android_fa.connect("fcm_topic_result", Callable(self, "_on_android_fcm_topic_result"))
	if _android_fa.has_signal("notification_permission_result"):
		_android_fa.connect("notification_permission_result", Callable(self, "_on_android_notif_perm"))


func _on_android_fcm_token(token: String) -> void:
	fcm_token = token
	if OS.is_debug_build():
		print("[FCM] Token received (%d chars)" % token.length())
	fcm_token_received.emit(token)


func _on_android_fcm_message(title: String, body: String, data_json: String) -> void:
	var data: Dictionary = {}
	if not data_json.is_empty():
		var parsed: Variant = JSON.parse_string(data_json)
		if parsed is Dictionary:
			data = parsed
	if OS.is_debug_build():
		print("[FCM] Message: %s | %s | %s" % [title, body, data_json])
	fcm_message_received.emit(title, body, data)


func _on_android_fcm_topic_result(topic: String, subscribed: bool, success: bool) -> void:
	if OS.is_debug_build():
		print("[FCM] Topic %s (%s): %s" % [topic, "sub" if subscribed else "unsub", str(success)])
	fcm_topic_result.emit(topic, subscribed, success)


func _on_android_notif_perm(granted: bool) -> void:
	notification_permission_result.emit(granted)


func is_native_ready() -> bool:
	if _android_fa == null:
		return false
	if _android_fa.has_method("isAvailable"):
		return bool(_android_fa.call("isAvailable"))
	return true


# =============================================================================
# Firebase Analytics
# =============================================================================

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


# =============================================================================
# Firebase Cloud Messaging (FCM)
# =============================================================================

func request_fcm_token() -> void:
	if _android_fa != null and _android_fa.has_method("getFcmToken"):
		_android_fa.call("getFcmToken")


func get_fcm_token() -> String:
	return fcm_token


func subscribe_topic(topic: String) -> void:
	var clean_topic := _sanitize_topic(topic)
	if clean_topic.is_empty():
		return
	if _android_fa != null and _android_fa.has_method("subscribeToTopic"):
		_android_fa.call("subscribeToTopic", clean_topic)


func unsubscribe_topic(topic: String) -> void:
	var clean_topic := _sanitize_topic(topic)
	if clean_topic.is_empty():
		return
	if _android_fa != null and _android_fa.has_method("unsubscribeFromTopic"):
		_android_fa.call("unsubscribeFromTopic", clean_topic)


func has_notification_permission() -> bool:
	if _android_fa != null and _android_fa.has_method("hasNotificationPermission"):
		return bool(_android_fa.call("hasNotificationPermission"))
	return true


func request_notification_permission() -> void:
	if _android_fa != null and _android_fa.has_method("requestNotificationPermission"):
		_notif_prompted = true
		_android_fa.call("requestNotificationPermission")
	else:
		notification_permission_result.emit(true)


func ensure_notification_permission_once() -> void:
	if _notif_prompted or has_notification_permission():
		return
	request_notification_permission()


func get_initial_push_data() -> Dictionary:
	if _android_fa == null or not _android_fa.has_method("getInitialPushData"):
		return {}
	var raw := String(_android_fa.call("getInitialPushData"))
	if raw.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(raw)
	return parsed if parsed is Dictionary else {}


# =============================================================================
# Sanitizers
# =============================================================================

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


func _sanitize_topic(raw: String) -> String:
	var s := raw.strip_edges()
	var out := ""
	for i in range(s.length()):
		var ch := s[i]
		if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch >= "0" and ch <= "9") or ch == "_" or ch == "-" or ch == "." or ch == "~" or ch == "%":
			out += ch
	return out.left(100)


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
