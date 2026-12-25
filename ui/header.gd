class_name Header
extends PanelContainer
## Hanya yang selalu dibutuhkan: uang, penghasilan per detik, dan tombol pengaturan.
## Nama kelas sudah tertulis di papan toko.

const INCOME_EVERY := 0.5
const TALL := 104

var settings := BigButton.new()

var _money := Parts.label("", "OnGreenCash")
var _income := Parts.label("", "OnGreen")
var _coin := ShopArt.Part.new(_paint_coin)
var _money_shown := -1
var _income_shown := -1
var _income_wait := 0.0


func _init() -> void:
	theme_type_variation = "Bar"
	custom_minimum_size.y = TALL
	settings.theme_type_variation = "Gear"
	settings.draw.connect(_draw_gear)
	var room := Control.new()
	room.custom_minimum_size.x = 72
	room.add_child(_coin)
	room.resized.connect(func() -> void: _coin.position = room.size / 2.0)
	var words := Parts.column(-6, [_money, _income])
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(Parts.row(12, [room, words, settings]))


func refresh(shop: Shop, delta: float) -> void:
	if _money_shown != shop.money:
		_money_shown = shop.money
		_money.text = Format.steady(shop.money)
	_income_wait -= delta
	if _income_wait <= 0.0:
		_income_wait = INCOME_EVERY
		var income := int(shop.income_per_second())
		if _income_shown != income:
			_income_shown = income
			_income.text = "+" + Format.steady(income) + " per detik"


func _paint_coin(ci: ShopBrush) -> void:
	ShopArt.oval(ci, Vector2.ZERO, Vector2(33, 33), ShopTheme.YELLOW, 4.0)
	ShopArt.oval(ci, Vector2.ZERO, Vector2(24, 24), Color("ffbf3a"), 0.0)
	ShopArt.text(ci, "Rp", Vector2(0, 1), 27, ShopTheme.INK)


func _draw_gear() -> void:
	var center := settings.size / 2.0
	var ci := ShopBrush.new()
	ci.draw_colored_polygon(ShopArt.star(center, 25.0, 18.0, 9), ShopTheme.CREAM)
	ci.draw_circle(center, 19.0, ShopTheme.CREAM)
	ci.draw_circle(center, 8.0, ShopTheme.GREEN)
	ci.paint(settings)
