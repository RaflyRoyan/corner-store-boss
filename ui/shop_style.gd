class_name ShopStyle
extends RefCounted
## Warna dan bahan toko untuk setiap kelas.

var index := 0
var wall := Color("f6dfa8")
var wall_alt := Color("f2d797")
var wall_line := Color("e6c988")
var base := Color("5fa98a")
var base_top := Color("d9f0df")
var floor_a := Color("f0d3a6")
var floor_b := Color("e3b98a")
var floor_mark := Color("e0a878")
var frame := Color("c58a4d")
var frame_light := Color("dda968")
var inside := Color("7a4a2c")
var inside_line := Color("6a3f25")
var plate := ShopTheme.GREEN
var plate_text := ShopTheme.CREAM
var counter := ShopTheme.GREEN
var counter_top := Color("dda968")
var sign_fill := Color("8a5630")
var sign_text := ShopTheme.CREAM
var cloth := Color("d9785f")
var cloth_alt := Color("f3dcae")
var apron := ShopTheme.GREEN
var awning_a := ShopTheme.RED
var awning_b := ShopTheme.CREAM


static func of(shop_class: int) -> ShopStyle:
	var style := ShopStyle.new()
	style.index = clampi(shop_class, 0, 3)
	match style.index:
		1:
			style._set_walls("cfe8dc", "c3e0d2", "a9cdbd", "2f8a78", "f6f1dc")
			style._set_floor("f7f0dd", "9fcdbd", "7db7a5")
			style._set_shelves("3a9c86", "f6f1dc", "f3e6c4", "e2d1a6")
			style.plate = Color("a8421f")
			style.counter = Color("c4572c")
			style.counter_top = Color("f6f1dc")
			style.sign_fill = Color("a8421f")
			style.apron = Color("a8421f")
			style.cloth = Color("e9a13b")
			style.cloth_alt = Color("fff3d6")
			style.awning_a = Color("1f7a68")
		2:
			style._set_walls("eef5fb", "e4eef8", "cfdeec", "2465b4", "e8463c")
			style._set_floor("fbfdff", "e3ecf4", "d3dfea")
			style._set_shelves("dfe7ee", "ffffff", "c3d3e2", "b0c4d6")
			style.plate = Color("1f58a0")
			style.counter = Color("2465b4")
			style.counter_top = Color("ffffff")
			style.sign_fill = Color("1f58a0")
			style.apron = Color("c9342b")
			style.cloth = Color("7fa6d1")
			style.cloth_alt = Color("e4eef8")
			style.awning_a = Color("1f58a0")
			style.awning_b = Color("ffffff")
		3:
			style._set_walls("4a2f63", "543770", "6b4a8a", "2e1b42", "f2c14e")
			style._set_floor("f4e9dc", "cdb5c9", "b795b4")
			style._set_shelves("d9a63a", "ffe39a", "38224f", "452c60")
			style.plate = Color("2e1b42")
			style.plate_text = Color("ffdf85")
			style.counter = Color("2e1b42")
			style.counter_top = Color("f2c14e")
			style.sign_fill = Color("2e1b42")
			style.sign_text = Color("ffdf85")
			style.apron = Color("6a2f8f")
			style.cloth = Color("8d5fb0")
			style.cloth_alt = Color("d8b8ea")
			style.awning_a = Color("5a2d7c")
			style.awning_b = Color("ffdf85")
	return style


func _set_walls(fill: String, alt: String, line: String, low: String, trim: String) -> void:
	wall = Color(fill)
	wall_alt = Color(alt)
	wall_line = Color(line)
	base = Color(low)
	base_top = Color(trim)


func _set_floor(light: String, dark: String, mark: String) -> void:
	floor_a = Color(light)
	floor_b = Color(dark)
	floor_mark = Color(mark)


func _set_shelves(body: String, board: String, back: String, back_line: String) -> void:
	frame = Color(body)
	frame_light = Color(board)
	inside = Color(back)
	inside_line = Color(back_line)
