extends Node
# PlayGamesClient.gd — Layanan game Play v2 (hanya build Android yang memuat plugin CupTipPlayGames).

signal auth_changed(ok: bool)

var authenticated: bool = false
var _plugin: Object = null

func _ready() -> void:
	if not Engine.has_singleton("CupTipPlayGames"):
		return
	_plugin = Engine.get_singleton("CupTipPlayGames")
	_plugin.connect("auth_changed", _on_auth_changed)
	_plugin.checkAuth()

func available() -> bool:
	return _plugin != null

func sign_in() -> void:
	if _plugin != null:
		_plugin.signIn()

func _on_auth_changed(ok: bool) -> void:
	authenticated = ok
	print("[PlayGames] terautentikasi: ", ok)
	auth_changed.emit(ok)
