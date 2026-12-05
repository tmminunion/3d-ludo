extends RefCounted
# ToonStyle.gd — Token warna + pembuat StyleBox untuk UI gaya "toon" cerah
# (panel biru bingkai emas, tombol 3D bertepi tebal, dropdown bulat) dipakai sub-menu Lobi Ludo.
# Murni static (tanpa kelas dalam) supaya aman dipanggil dari kelas dalam ToonKit.

const GOLD: Color = Color(1.0, 0.78, 0.18)
const GOLD_DK: Color = Color(0.78, 0.46, 0.06)
const PANEL_BLUE: Color = Color(0.10, 0.31, 0.78)
const PANEL_DEEP: Color = Color(0.05, 0.17, 0.52)
const PANEL_LIGHT: Color = Color(0.22, 0.52, 0.98)
const INK_BLUE: Color = Color(0.04, 0.12, 0.40)
const TEXT_SOFT: Color = Color(0.82, 0.93, 1.0)

# Warna tombol 3D per jenis
const KIND_COLORS: Dictionary = {
	"gold": Color(1.0, 0.72, 0.12),
	"orange": Color(1.0, 0.55, 0.12),
	"blue": Color(0.16, 0.52, 0.98),
	"red": Color(0.92, 0.22, 0.26),
	"green": Color(0.20, 0.76, 0.36),
	"slate": Color(0.38, 0.46, 0.62),
}

# Warna tombol pilihan pion (indeks sama dengan TeamColors: biru, merah, kuning, hijau)
const TEAM_BTN: Array = [
	Color(0.16, 0.52, 0.98),
	Color(0.92, 0.22, 0.26),
	Color(1.0, 0.72, 0.12),
	Color(0.20, 0.76, 0.36),
]

static func kind_color(kind: String) -> Color:
	return KIND_COLORS.get(kind, KIND_COLORS["blue"]) as Color

static func team_btn_color(idx: int) -> Color:
	return TEAM_BTN[clampi(idx, 0, TEAM_BTN.size() - 1)] as Color

# Teks gelap bila latar terang (kuning), putih bila latar gelap
static func contrast_text(bg: Color) -> Color:
	var lum: float = bg.r * 0.299 + bg.g * 0.587 + bg.b * 0.114
	return Color(0.22, 0.12, 0.02) if lum > 0.62 else Color(1, 1, 1)

static func with_margins(sb: StyleBoxFlat, l: float, t: float, r: float, b: float) -> StyleBoxFlat:
	sb.content_margin_left = l
	sb.content_margin_top = t
	sb.content_margin_right = r
	sb.content_margin_bottom = b
	return sb

static func sbox(bg: Color, radius: int, border: Color, bw: int, bottom_bw: int = -1, shadow: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_color = border
	sb.border_width_left = bw
	sb.border_width_top = bw
	sb.border_width_right = bw
	sb.border_width_bottom = bw if bottom_bw < 0 else bottom_bw
	if shadow > 0:
		sb.shadow_color = Color(0.0, 0.05, 0.25, 0.42)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 3)
	return sb

# StyleBox tombol 3D: tepi atas/samping tipis, bawah tebal (bibir). Saat ditekan bibir menipis & teks turun.
static func btn_box(base: Color, radius: int, pressed: bool, pad_h: float = 16.0) -> StyleBoxFlat:
	var rim: Color = base.darkened(0.42)
	var sb: StyleBoxFlat = sbox(base, radius, rim, 3, 3 if pressed else 7, 6 if not pressed else 2)
	if pressed:
		return with_margins(sb, pad_h, 10.0, pad_h, 5.0)
	return with_margins(sb, pad_h, 6.0, pad_h, 9.0)

static func style_button(b: Button, base: Color, fs: int, radius: int = 18, text_col: Color = Color(1, 1, 1), outline_col: Color = Color(-1, -1, -1), pad_h: float = 16.0) -> void:
	var ol: Color = outline_col if outline_col.r >= 0.0 else base.darkened(0.55)
	b.add_theme_stylebox_override("normal", btn_box(base, radius, false, pad_h))
	b.add_theme_stylebox_override("hover", btn_box(base.lightened(0.12), radius, false, pad_h))
	b.add_theme_stylebox_override("pressed", btn_box(base.darkened(0.10), radius, true, pad_h))
	b.add_theme_stylebox_override("disabled", btn_box(Color(0.42, 0.50, 0.66), radius, false, pad_h))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_font_size_override("font_size", fs)
	for cn in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(cn, text_col)
	b.add_theme_color_override("font_disabled_color", Color(0.86, 0.90, 0.98, 0.85))
	b.add_theme_color_override("font_outline_color", ol)
	b.add_theme_constant_override("outline_size", maxi(4, int(fs * 0.34)))
