extends Node
# PlayGamesClient.gd — Layanan game Play v2 (hanya build Android yang memuat plugin CupTipPlayGames).

signal auth_changed(ok: bool)

# Isi dengan ID dari Play Console (Layanan Game Play -> Dapatkan resource). Kosong = dilewati.
const ACHIEVEMENTS: Dictionary = {"first_win": "", "hunter": "", "veteran": "", "champion": ""}
const LEADERBOARD_WINS: String = ""
const STEPS: Dictionary = {"hunter": 50, "veteran": 25, "champion": 10}
const SAVE_PATH: String = "user://playgames.cfg"

var matches: int = 0
var wins: int = 0
var captures: int = 0

var authenticated: bool = false
var _plugin: Object = null

func _ready() -> void:
	_load()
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
	if ok:
		_push()
	auth_changed.emit(ok)

# Dipanggil sekali di akhir pertandingan
func report_match(won: bool, caps: int) -> void:
	matches += 1
	if won:
		wins += 1
	captures += maxi(0, caps)
	_save()
	_push()

func show_achievements() -> void:
	if _plugin == null:
		return
	if authenticated:
		_plugin.showAchievements()
	else:
		sign_in()

func show_leaderboards() -> void:
	if _plugin == null:
		return
	if authenticated:
		_plugin.showLeaderboards()
	else:
		sign_in()

# Mengirim total (bukan selisih) sehingga yang gagal terkirim ikut tersusul
func _push() -> void:
	if _plugin == null or not authenticated:
		return
	if wins > 0 and String(ACHIEVEMENTS["first_win"]) != "":
		_plugin.unlockAchievement(String(ACHIEVEMENTS["first_win"]))
	var totals: Dictionary = {"hunter": captures, "veteran": matches, "champion": wins}
	for key in totals:
		var id: String = String(ACHIEVEMENTS[key])
		var n: int = mini(int(totals[key]), int(STEPS[key]))
		if id != "" and n > 0:
			_plugin.setAchievementSteps(id, n)
	if wins > 0 and LEADERBOARD_WINS != "":
		_plugin.submitScore(LEADERBOARD_WINS, wins)

func _load() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return
	matches = int(cf.get_value("stats", "matches", 0))
	wins = int(cf.get_value("stats", "wins", 0))
	captures = int(cf.get_value("stats", "captures", 0))

func _save() -> void:
	var cf := ConfigFile.new()
	cf.set_value("stats", "matches", matches)
	cf.set_value("stats", "wins", wins)
	cf.set_value("stats", "captures", captures)
	cf.save(SAVE_PATH)
