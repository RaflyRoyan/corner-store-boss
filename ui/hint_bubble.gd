class_name HintBubble
extends Control
## Balon petunjuk dan lingkaran berdenyut pada sasaran. Tidak pernah menahan sentuhan.

const GAP := 26.0
const EDGE := 14.0

var _target := Rect2()
var _label := Parts.label("", "Strong", true)
var _panel := Parts.panel("Hint", _label)
var _ring := StyleBoxFlat.new()
var _beat := 0.0
## Tangan yang mengetuk, untuk sasaran yang luas.
var _hand := ShopArt.Part.new(_paint_hand)


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_panel.mouse_filter = MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.custom_minimum_size.x = 480
	_ring.draw_center = false
	_ring.set_border_width_all(6)
	_ring.set_corner_radius_all(20)
	_ring.anti_aliasing = true
	add_child(_panel)
	add_child(_hand)
	hide()


func words() -> String:
	return _label.text if visible else ""


func say(text: String, with_hand := false) -> void:
	_hand.visible = with_hand
	_label.text = text
	_panel.reset_size()
	_beat = 0.0
	show()


## `target` dalam koordinat balon ini; dipanggil setiap frame karena sasarannya bisa bergerak.
func point_at(target: Rect2, delta: float) -> void:
	_beat += delta
	_target = target
	var box := _panel.size
	var above := target.position.y - GAP - box.y > EDGE
	_panel.position = Vector2(clampf(target.get_center().x - box.x / 2.0, EDGE, maxf(EDGE, size.x - box.x - EDGE)),
			target.position.y - GAP - box.y if above else target.end.y + GAP)
	_hand.position = target.get_center() + Vector2(6, 10)
	_hand.scale = Vector2.ONE * (1.0 + 0.12 * sin(_beat * 6.0))
	queue_redraw()


func _draw() -> void:
	var wave := 5.0 + 4.0 * sin(_beat * 6.0)
	for layer: Array in [[ShopTheme.INK, 3.0], [ShopTheme.YELLOW, 0.0]]:
		_ring.border_color = layer[0]
		_ring.set_border_width_all(6 + int(layer[1] * 2.0))
		draw_style_box(_ring, _target.grow(wave + layer[1]))
	var above := _panel.position.y < _target.position.y
	var from := _panel.position.y + _panel.size.y - 3.0 if above else _panel.position.y + 3.0
	var tip := _target.position.y - 4.0 if above else _target.end.y + 4.0
	var x := clampf(_target.get_center().x, _panel.position.x + 30.0, _panel.position.x + _panel.size.x - 30.0)
	draw_colored_polygon([Vector2(x - 20, from), Vector2(x + 20, from), Vector2(_target.get_center().x, tip)], ShopTheme.INK)


func _paint_hand(ci: ShopBrush) -> void:
	var skin := ShopLook.SKINS[0]
	for i in 3:
		ShopArt.limb(ci, Vector2(24 + i * 17, 46 + i * 5), Vector2(24 + i * 17, 74), 18.0, skin)
	ShopArt.limb(ci, Vector2(6, 8), Vector2(6, 78), 20.0, skin)
	ShopArt.limb(ci, Vector2(-16, 66), Vector2(6, 88), 18.0, skin)
	ShopArt.block(ci, Rect2(-3, 66, 70, 42), skin, 18)
	ci.draw_rect(Rect2(0, 58, 60, 22), skin)
	ShopArt.block(ci, Rect2(0, 104, 64, 22), ShopTheme.GREEN, 6)
