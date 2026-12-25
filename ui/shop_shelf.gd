class_name ShopShelf
extends Node2D
## Satu rak barang. Makin tinggi tingkatnya makin penuh dan makin mewah;
## barang yang belum dibuka tertutup kain dengan biaya membukanya.

const TEXT_SIZE := 24
const COLUMNS := 5
const TIERS := 2
const PLATE := 34.0
## Tingkat yang menambah hiasan rak dan satu bintang.
const STAGES := [10, 25, 50, 100]
const TRIMS: Array[Color] = [Color("c98549"), Color("cfd8de"), Color("ffcf45"), Color("ff7a6b")]
const POP_SECONDS := 0.5

var id := &""
var level := -1
var locked := true
## Biaya membuka, ditulis pada kain.
var price := ""
var affordable := false

var _title := ""
var _style: ShopStyle
var _size := Vector2.ZERO
var _pop_left := 0.0
var _beat := 0.0
var _cabinet := ShopArt.Part.new(_paint_cabinet)
var _goods := ShopArt.Part.new(_paint_goods)
var _cover := ShopArt.Part.new(_paint_cover)
var _tag := ShopArt.Part.new(_paint_tag)


func _init(goods: StringName, title: String) -> void:
	id = goods
	_title = title
	for part: ShopArt.Part in [_cabinet, _goods, _cover, _tag]:
		add_child(part)


func place(rect: Rect2, style: ShopStyle) -> void:
	position = rect.position
	_size = rect.size
	_style = style
	_goods.position = Vector2(_size.x / 2.0, _inside().end.y)
	_tag.position = Vector2(_size.x / 2.0, _size.y - 15.0)
	for part: CanvasItem in [_cabinet, _goods, _cover, _tag]:
		part.queue_redraw()


func show_level(value: int) -> void:
	if level == value:
		return
	var grew := goods_shown()
	var stage_before := stage()
	level = value
	locked = level < 1
	_cover.visible = locked
	_tag.queue_redraw()
	if goods_shown() != grew:
		_goods.queue_redraw()
	if stage() != stage_before:
		_cabinet.queue_redraw()


func show_price(words: String, can_buy: bool) -> void:
	if price != words or affordable != can_buy:
		price = words
		affordable = can_buy
		_tag.queue_redraw()


func goods_shown() -> int:
	return 0 if level < 1 else mini(COLUMNS * TIERS, level + 2)


func stage() -> int:
	var count := 0
	for needed: int in STAGES:
		if level >= needed:
			count += 1
	return count


func center() -> Vector2:
	return position + Vector2(_size.x / 2.0, _size.y * 0.6)


func pop() -> void:
	_pop_left = POP_SECONDS


func animate(delta: float) -> void:
	if _pop_left > 0.0:
		_pop_left = maxf(0.0, _pop_left - delta)
		var wave := ShopArt.spring(_pop_left, POP_SECONDS)
		_goods.scale = Vector2(1.0 - wave * 0.08, 1.0 + wave * 0.26)
		_tag.scale = Vector2.ONE * (1.0 + absf(wave) * 0.35)
	elif locked and affordable:
		_beat += delta
		_tag.scale = Vector2.ONE * (1.0 + 0.05 * sin(_beat * 5.0))
	elif _tag.scale != Vector2.ONE:
		_tag.scale = Vector2.ONE


func _inside() -> Rect2:
	return Rect2(8, PLATE + 2.0, _size.x - 16.0, _size.y - PLATE - 9.0)


# --- Gambar ---

func _paint_cabinet(ci: ShopBrush) -> void:
	var inside := _inside()
	var tier := inside.size.y / TIERS
	var fancy := stage()
	var trim := TRIMS[fancy - 1] if fancy > 0 else _style.frame
	ShopArt.flat(ci, Rect2(3, _size.y - 4, _size.x - 6, 9), ShopArt.SHADOW, 4)
	ShopArt.block(ci, Rect2(0, PLATE - 14, _size.x, _size.y - PLATE + 12), trim, 8, 3)
	if fancy > 0:
		ShopArt.flat(ci, Rect2(4, PLATE - 8, 2.5, _size.y - PLATE), trim.lightened(0.5), 1)
	ShopArt.flat(ci, inside, _style.inside)
	if id == &"susu":
		# Susu selalu di lemari pendingin.
		ShopArt.flat(ci, inside, Color("a9d8ea"))
		ShopArt.flat(ci, Rect2(inside.position + Vector2(4, 3), Vector2(inside.size.x - 8, 6)), Color("effcff"), 3)
	else:
		for i in range(1, 6):
			var x := inside.position.x + inside.size.x * i / 6.0
			ci.draw_line(Vector2(x, inside.position.y), Vector2(x, inside.end.y), _style.inside_line, 2.0)
	ci.draw_polygon(PackedVector2Array([inside.position, Vector2(inside.end.x, inside.position.y),
			Vector2(inside.end.x, inside.position.y + 16), Vector2(inside.position.x, inside.position.y + 16)]),
			PackedColorArray([Color(0, 0, 0, 0.28), Color(0, 0, 0, 0.28), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
	if fancy >= 2 or _style.index >= 2:
		# Lampu rak.
		for x in [0.25, 0.75]:
			var at := Vector2(inside.position.x + inside.size.x * x, inside.position.y + 2)
			ci.draw_polygon(PackedVector2Array([at + Vector2(-8, 0), at + Vector2(8, 0), at + Vector2(34, inside.size.y - 6), at + Vector2(-34, inside.size.y - 6)]),
					PackedColorArray([Color(1, 0.96, 0.7, 0.5), Color(1, 0.96, 0.7, 0.5), Color(1, 0.96, 0.7, 0), Color(1, 0.96, 0.7, 0)]))
	for i in TIERS:
		var y := inside.position.y + tier * (i + 1)
		ShopArt.block(ci, Rect2(inside.position.x - 4, y - 5, inside.size.x + 8, 8), _style.frame_light, 3, 2)
	var plate := Rect2(2, 0, _size.x - 4, PLATE)
	ShopArt.flat(ci, Rect2(plate.position + Vector2(0, 3), plate.size), ShopArt.SHADOW, 8)
	ShopArt.block(ci, plate, _style.plate, 8)
	ShopArt.text(ci, _title, plate.get_center(), TEXT_SIZE, _style.plate_text)


func _paint_goods(ci: ShopBrush) -> void:
	var inside := _inside()
	var tier := inside.size.y / TIERS
	var pitch := (inside.size.x - 8.0) / COLUMNS
	var size_scale := minf((tier - 8.0) / 42.0, pitch / 31.0)
	for i in goods_shown():
		# Papan atas terisi lebih dulu; tanda tingkat ada di papan bawah.
		@warning_ignore("integer_division")
		var row := i / COLUMNS
		var column := i % COLUMNS
		var at := Vector2((column - (COLUMNS - 1) / 2.0) * pitch, -5.0 - (TIERS - 1 - row) * tier)
		ci.draw_set_transform(at, 0.0, Vector2.ONE * size_scale)
		ShopArt.oval(ci, Vector2.ZERO, Vector2(15, 3), Color(0, 0, 0, 0.25), 0.0)
		ShopArt.goods(ci, id)
	ci.draw_set_transform(Vector2.ZERO)


## Kain penutup bergelombang.
func _paint_cover(ci: ShopBrush) -> void:
	var inside := _inside().grow(1.0)
	var folds := 6
	var wide := inside.size.x / folds
	ShopArt.block(ci, inside, _style.cloth, 3, 2)
	for i in folds:
		var x := inside.position.x + i * wide
		if i % 2 == 1:
			ShopArt.flat(ci, Rect2(x, inside.position.y + 2, wide, inside.size.y - 8), _style.cloth_alt)
		ShopArt.oval(ci, Vector2(x + wide / 2.0, inside.end.y - 5), Vector2(wide / 2.0, 6), _style.cloth_alt if i % 2 == 1 else _style.cloth, 1.5)
	# Gembok.
	var at := Vector2(_size.x / 2.0, inside.position.y + inside.size.y * 0.33)
	ci.draw_arc(at + Vector2(0, -6), 9, PI, TAU, 14, ShopArt.LINE, 6.0)
	ci.draw_arc(at + Vector2(0, -6), 9, PI, TAU, 14, Color("cfd8de"), 2.5)
	ShopArt.block(ci, Rect2(at.x - 14, at.y - 6, 28, 22), ShopTheme.YELLOW, 5)
	ShopArt.oval(ci, at + Vector2(0, 4), Vector2(3.5, 4), ShopArt.LINE, 0.0)


func _paint_tag(ci: ShopBrush) -> void:
	if locked:
		if price == "":
			return
		var wide := ShopArt.text_width(price, TEXT_SIZE) + (42.0 if affordable else 18.0)
		ShopArt.block(ci, Rect2(-wide / 2.0, -17, wide, 32), ShopTheme.YELLOW if affordable else ShopTheme.CARD, 8)
		var shift := 0.0
		if affordable:
			# Panah berarti uangnya cukup.
			var x := -wide / 2.0 + 17.0
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x, -11), Vector2(x + 9, -1), Vector2(x + 4, -1), Vector2(x + 4, 9),
					Vector2(x - 4, 9), Vector2(x - 4, -1), Vector2(x - 9, -1)]), ShopTheme.GREEN)
			shift = 12.0
		ShopArt.text(ci, price, Vector2(shift, -1), TEXT_SIZE, ShopTheme.INK)
		return
	var stars := stage()
	var words := "Tk %d" % level
	var wide := ShopArt.text_width(words, TEXT_SIZE) + 18.0
	var whole := wide + stars * 17.0
	ShopArt.block(ci, Rect2(-whole / 2.0, -16, whole, 30), ShopTheme.CARD, 8)
	ShopArt.text(ci, words, Vector2(-whole / 2.0 + wide / 2.0, -1), TEXT_SIZE, ShopTheme.INK)
	for i in stars:
		ShopArt.shape(ci, ShopArt.star(Vector2(-whole / 2.0 + wide + 4.0 + i * 17.0, -1), 9.5, 4.5, 5), ShopTheme.YELLOW, 1.5)
