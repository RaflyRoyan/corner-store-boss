class_name ShopTill
extends Node2D
## Meja kasir. Titik nol di sudut kiri bawah meja.

const WIDE := 152.0
const TALL := 54.0
## Tingkat Kasir cepat yang mengganti mesinnya.
const FAST_LEVEL := 5
const POP_SECONDS := 0.35
const BAR := Rect2(12, -13, WIDE - 24, 9)

var fast := false

var _style: ShopStyle
var _pop_left := 0.0
var _progress := 0.0
var _goal := 0.0
var _desk := ShopArt.Part.new(_paint_desk)
var _register := ShopArt.Part.new(_paint_register, Vector2(110, -TALL - 2))
## Batang kemajuan hanya diregangkan, tidak digambar ulang.
var _bar := ShopArt.Part.new(_paint_bar, BAR.position + Vector2(2, 2))


func _init() -> void:
	for part: ShopArt.Part in [_desk, _register, _bar]:
		add_child(part)


func dress(style: ShopStyle, quick: bool, size_scale: float) -> void:
	_style = style
	fast = quick
	scale = Vector2.ONE * size_scale
	for part: CanvasItem in [_desk, _register, _bar]:
		part.queue_redraw()


## Bagian layanan yang sudah selesai; batangnya mengejar dengan halus.
func show_progress(value: float) -> void:
	if value < _goal:
		_progress = 0.0
	_goal = value


func ring_up() -> void:
	if _pop_left < POP_SECONDS * 0.5:
		_pop_left = POP_SECONDS


func animate(delta: float) -> void:
	if _progress != _goal:
		_progress = move_toward(_progress, _goal, delta * maxf(1.0, (_goal - _progress) * 12.0))
	_bar.scale.x = maxf(0.001, _progress)
	if _pop_left > 0.0:
		_pop_left = maxf(0.0, _pop_left - delta)
		var wave := ShopArt.spring(_pop_left, POP_SECONDS)
		_register.scale = Vector2(1.0 - wave * 0.1, 1.0 + wave * 0.22)


## Titik munculnya uang, dalam koordinat induk.
func cash_point() -> Vector2:
	return position + Vector2(WIDE * 0.62, -TALL - 74.0) * scale


func _paint_desk(ci: ShopBrush) -> void:
	ShopArt.flat(ci, Rect2(2, -4, WIDE + 4, 9), ShopArt.SHADOW, 4)
	ShopArt.block(ci, Rect2(5, -TALL, WIDE - 10, TALL), _style.counter, 5, 3)
	ShopArt.block(ci, Rect2(0, -TALL - 6, WIDE, 14), _style.counter_top, 5, 3)
	ShopArt.block(ci, Rect2(20, -43, WIDE - 40, 27), ShopTheme.YELLOW, 6)
	ShopArt.text(ci, "KASIR", Vector2(WIDE / 2.0, -30), 26, ShopTheme.INK)
	ShopArt.block(ci, BAR, ShopTheme.INK, 4, 0)


func _paint_bar(ci: ShopBrush) -> void:
	ci.draw_rect(Rect2(0, 0, BAR.size.x - 4, BAR.size.y - 4), ShopTheme.YELLOW)


func _paint_register(ci: ShopBrush) -> void:
	if fast or _style.index >= 2:
		ShopArt.block(ci, Rect2(-28, -11, 56, 13), Color("3b4a57"), 4)
		ShopArt.block(ci, Rect2(-4, -19, 8, 10), Color("7b8a96"), 2)
		ShopArt.block(ci, Rect2(-27, -50, 54, 34), Color("26323c"), 7)
		ShopArt.flat(ci, Rect2(-21, -44, 42, 22), Color("7be0b0"), 3)
		if fast:
			ShopArt.shape(ci, PackedVector2Array([Vector2(3, -46), Vector2(-9, -32), Vector2(-1, -32), Vector2(-4, -20),
					Vector2(9, -35), Vector2(1, -35)]), ShopTheme.YELLOW, 2.0)
	else:
		ShopArt.block(ci, Rect2(-28, -14, 56, 16), Color("9c5a3a"), 4)
		ci.draw_line(Vector2(-9, -6), Vector2(9, -6), ShopArt.LINE, 3.0)
		ShopArt.shape(ci, PackedVector2Array([Vector2(-23, -14), Vector2(-17, -36), Vector2(17, -36), Vector2(23, -14)]), Color("e0705c"))
		for row in 2:
			for column in 4:
				ci.draw_circle(Vector2(-12 + column * 8, -29 + row * 8), 2.5, ShopTheme.CREAM)
		ShopArt.block(ci, Rect2(-18, -49, 36, 15), Color("cfe8c8"), 4)
