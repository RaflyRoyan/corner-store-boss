class_name ShopTheme
extends RefCounted
## Satu tema untuk semua layar: papan kayu hijau, kertas hangat, dan label harga kuning.

const PAPER := Color("f4ead2")
const CARD := Color("fffdf6")
const LINE := Color("dccba4")
const INK := Color("33261b")
const MUTED := Color("6a5440")
const GREEN := Color("1c5c44")
const GREEN_DARK := Color("123f2f")
const GREEN_SOFT := Color("dcebdd")
const CREAM := Color("fff6de")
const YELLOW := Color("ffd35c")
const ADVISED := Color("fff3d1")
const ORANGE := Color("ff9f45")
const RED := Color("a62b1f")
const RED_SOFT := Color("fbded6")
const DISABLED_BG := Color("e7dcc2")
const DISABLED_TEXT := Color("6e5c48")

## Pasangan warna teks dan latar yang dipakai; diperiksa oleh test.
const TEXT_PAIRS := [
	[INK, PAPER], [INK, CARD], [INK, YELLOW], [INK, ORANGE], [INK, GREEN_SOFT], [INK, RED_SOFT],
	[MUTED, CARD], [MUTED, PAPER], [CREAM, GREEN], [CREAM, GREEN_DARK], [YELLOW, GREEN],
	[CREAM, RED], [RED, CARD], [RED, PAPER], [GREEN, CARD], [GREEN, PAPER],
	[YELLOW, GREEN_DARK], [INK, DISABLED_BG], [GREEN, ADVISED], [MUTED, ADVISED],
	[GREEN_DARK, GREEN_SOFT], [DISABLED_TEXT, DISABLED_BG], [RED, RED_SOFT],
]

const BODY := 28
const SMALL := 26
const FONT := preload("res://ui/font/Baloo2.ttf")
const TOUCH := 96


static func build() -> Theme:
	var theme := Theme.new()
	var regular := font(500)
	var bold := font(700)
	var heavy := font(800)
	theme.default_font = regular
	theme.default_font_size = BODY
	theme.set_color("font_color", "Label", INK)
	theme.set_constant("line_spacing", "Label", 0)

	_label(theme, "Title", heavy, 44, INK)
	_label(theme, "Amount", heavy, 60, GREEN)
	_label(theme, "BigOn", heavy, 40, CREAM)
	_label(theme, "BigNoteOn", bold, SMALL, YELLOW)
	_label(theme, "Heading", heavy, 36, INK)
	_label(theme, "Strong", bold, BODY, INK)
	_label(theme, "Muted", regular, SMALL, MUTED)
	_label(theme, "Good", bold, SMALL, GREEN)
	_label(theme, "Level", bold, SMALL, GREEN_DARK)
	_label(theme, "OnGreen", bold, SMALL, CREAM)
	_label(theme, "OnGreenStrong", bold, 30, CREAM)
	_label(theme, "OnGreenCash", heavy, 50, YELLOW)
	_label(theme, "BuyNote", bold, SMALL, YELLOW)
	_label(theme, "BuyPrice", bold, 32, CREAM)
	_label(theme, "BuyNoteOff", regular, SMALL, DISABLED_TEXT)
	_label(theme, "BuyPriceOff", regular, 32, DISABLED_TEXT)

	_panel(theme, "Card", _box(CARD, LINE, 2, 22, 22, 20))
	_panel(theme, "Dock", _box(GREEN_DARK, GREEN_DARK, 0, 0, 12, 12))
	_panel(theme, "Sheet", _sheet())
	_panel(theme, "Bar", _box(GREEN, GREEN, 0, 0, 16, 0))
	_panel(theme, "Row", _box(CARD, LINE, 2, 20, 12, 8))
	_panel(theme, "RowAdvised", _box(ADVISED, GREEN, 4, 20, 12, 8))
	_panel(theme, "TabStrip", _box(PAPER, PAPER, 0, 0, 16, 6))
	_panel(theme, "Note", _box(YELLOW, INK, 3, 0, 16, 12))
	_panel(theme, "Dialog", _box(CARD, CARD, 0, 32, 32, 30))
	_panel(theme, "Hint", _box(YELLOW, INK, 4, 22, 20, 8))

	var tag := _box(GREEN, GREEN, 0, 12, 4, 0)
	_label(theme, "Tag", bold, 22, CREAM)
	theme.set_stylebox("normal", "Tag", tag)

	_button(theme, "Button", bold, 30, _box(CARD, GREEN, 3, 22, 14, 8), GREEN,
			_box(GREEN_SOFT, GREEN, 3, 22, 14, 8), GREEN_DARK)
	_variation(theme, "Primary", "Button")
	_button(theme, "Primary", heavy, 38, _box(GREEN, GREEN_DARK, 0, 22, 16, 10, 8), CREAM,
			_box(GREEN_DARK, GREEN_DARK, 0, 22, 16, 10), CREAM)
	_variation(theme, "Danger", "Button")
	_button(theme, "Danger", bold, 30, _box(RED, RED, 0, 22, 16, 10), CREAM,
			_box(RED.darkened(0.25), RED, 0, 22, 16, 10), CREAM)
	_variation(theme, "DangerQuiet", "Button")
	_button(theme, "DangerQuiet", bold, 30, _box(CARD, RED, 3, 22, 16, 10), RED,
			_box(RED_SOFT, RED, 3, 22, 16, 10), RED)
	_variation(theme, "Upgrade", "Button")
	_button(theme, "Upgrade", heavy, 40, _box(GREEN, GREEN.lightened(0.15), 3, 26, 14, 8), CREAM,
			_box(GREEN_DARK, GREEN.lightened(0.15), 3, 26, 14, 8), CREAM)
	_variation(theme, "UpgradeReady", "Button")
	_button(theme, "UpgradeReady", heavy, 40, _box(YELLOW, Color("d99a1e"), 0, 26, 14, 8, 9), INK,
			_box(YELLOW.darkened(0.1), YELLOW, 0, 26, 14, 8), INK)
	_label(theme, "BigInk", heavy, 40, INK)
	_label(theme, "BigNoteInk", bold, SMALL, INK)
	_variation(theme, "Close", "Button")
	_button(theme, "Close", bold, BODY, _box(PAPER, PAPER, 0, 24, 0, 0), INK, _box(DISABLED_BG, DISABLED_BG, 0, 24, 0, 0), INK)
	# Bisa dibeli: hijau menonjol. Belum bisa: datar dan pudar.
	_variation(theme, "Buy", "Button")
	_button(theme, "Buy", bold, BODY, _box(GREEN, GREEN_DARK, 0, 20, 8, 6, 7), CREAM,
			_box(GREEN_DARK, GREEN_DARK, 0, 20, 8, 6), CREAM)
	_variation(theme, "BuyOff", "Button")
	_button(theme, "BuyOff", bold, BODY, _box(DISABLED_BG, LINE, 2, 20, 8, 6), DISABLED_TEXT,
			_box(DISABLED_BG, LINE, 2, 20, 8, 6), DISABLED_TEXT)
	_variation(theme, "Tab", "Button")
	_button(theme, "Tab", bold, 30, _box(DISABLED_BG, DISABLED_BG, 0, 24, 6, 6), INK, _box(LINE, LINE, 0, 24, 6, 6), INK)
	_variation(theme, "TabOn", "Button")
	_button(theme, "TabOn", bold, 30, _box(GREEN, GREEN, 0, 24, 6, 6), CREAM, _box(GREEN, GREEN, 0, 24, 6, 6), CREAM)
	_variation(theme, "Gear", "Button")
	_button(theme, "Gear", bold, BODY, _box(GREEN, GREEN, 0, 24, 0, 0), CREAM, _box(GREEN_DARK, GREEN_DARK, 0, 24, 0, 0), CREAM)
	# Mode Ramai: mengisi, siap, dan aktif berbeda warna, garis tepi, dan tulisan.
	for style: Array in [["RushFilling", PAPER, LINE, INK], ["RushReady", ORANGE, CREAM, INK], ["RushActive", RED, INK, CREAM]]:
		_variation(theme, style[0], "Button")
		_button(theme, style[0], bold, BODY, _box(style[1], style[2], 4, 26, 16, 8), style[3],
				_box(style[1].darkened(0.08), style[2], 4, 26, 16, 8), style[3])

	for part in ["scroll", "scroll_focus"]:
		theme.set_stylebox(part, "VScrollBar", _box(PAPER, PAPER, 0, 4, 4, 0))
	for part in ["grabber", "grabber_highlight", "grabber_pressed"]:
		theme.set_stylebox(part, "VScrollBar", _box(LINE, LINE, 0, 4, 4, 0))
	return theme


## Angka selebar sama (tnum) supaya kolom uang rata dan tidak bergoyang saat berubah.
static func font(weight: int) -> FontVariation:
	var names := TextServerManager.get_primary_interface()
	var made := FontVariation.new()
	made.base_font = FONT
	# Baris bawaan font ini sangat tinggi.
	made.spacing_top = -4
	made.spacing_bottom = -7
	made.variation_opentype = {names.name_to_tag("wght"): weight}
	made.opentype_features = {names.name_to_tag("tnum"): 1}
	return made


## Hanya sudut atas yang membulat karena panel menempel di tepi bawah layar.
static func _sheet() -> StyleBoxFlat:
	var box := _box(PAPER, PAPER, 0, 36, 0, 0)
	box.corner_radius_bottom_left = 0
	box.corner_radius_bottom_right = 0
	return box


static func _box(fill: Color, border: Color, width: int, radius: int, side: int, top: int,
		lip := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = side
	box.content_margin_right = side
	box.content_margin_top = top
	box.content_margin_bottom = top
	if lip > 0:
		box.border_width_bottom = lip
	return box


static func _variation(theme: Theme, variation: String, base: String) -> void:
	theme.set_type_variation(variation, base)


static func _label(theme: Theme, variation: String, font: Font, size: int, color: Color) -> void:
	_variation(theme, variation, "Label")
	theme.set_font("font", variation, font)
	theme.set_font_size("font_size", variation, size)
	theme.set_color("font_color", variation, color)


static func _panel(theme: Theme, variation: String, box: StyleBox) -> void:
	_variation(theme, variation, "PanelContainer")
	theme.set_stylebox("panel", variation, box)


static func _button(theme: Theme, type: String, font: Font, size: int, normal: StyleBox,
		color: Color, pressed: StyleBox, pressed_color: Color) -> void:
	theme.set_font("font", type, font)
	theme.set_font_size("font_size", type, size)
	for part in ["normal", "hover"]:
		theme.set_stylebox(part, type, normal)
	for part in ["pressed", "hover_pressed"]:
		theme.set_stylebox(part, type, pressed)
	var off: StyleBoxFlat = normal.duplicate()
	off.bg_color = DISABLED_BG
	off.border_color = LINE
	theme.set_stylebox("disabled", type, off)
	theme.set_stylebox("focus", type, StyleBoxEmpty.new())
	for part in ["font_color", "font_hover_color", "font_focus_color"]:
		theme.set_color(part, type, color)
	for part in ["font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(part, type, pressed_color)
	theme.set_color("font_disabled_color", type, DISABLED_TEXT)
