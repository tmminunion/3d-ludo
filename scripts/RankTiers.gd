class_name RankTiers
extends RefCounted
# Batas tier rank 3D Ludo. Lebar tiap tier dua kali lipat: batas bawah = top x [0,1,3,7,15,31] / 31.
# `top` (RP minimum Raja) diatur dari Admin Panel dan dikirim server lewat app_config.ludo_rank.
# Nilai bawaan 2480 = hasil kalibrasi simulasi + bonus map (Prajurit 0, Ksatria 80, Tumenggung 240, Adipati 560, Patih 1200, Raja 2480).

const NAMES: Array = ["Prajurit", "Ksatria", "Tumenggung", "Adipati", "Patih", "Raja"]
const UNITS: Array = [0, 1, 3, 7, 15, 31]
const DEFAULT_TOP: int = 2480

static var top: int = DEFAULT_TOP

static func apply_top(v: int) -> void:
	top = clampi(v, 310, 20000)

static func mins() -> Array:
	var out: Array = []
	for u in UNITS:
		out.append(int(round(float(int(u)) * float(top) / 31.0)))
	return out

# Format lama [[min, "Nama"], ...] untuk kode yang sudah memakainya
static func tiers() -> Array:
	var m: Array = mins()
	var out: Array = []
	for i in range(NAMES.size()):
		out.append([int(m[i]), String(NAMES[i])])
	return out
