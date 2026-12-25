class_name ShopBanner
extends Node2D
## Dua pesan di atas adegan: toko penuh, dan perayaan naik kelas.

const FULL_SECONDS := 1.5
const PARTY_SECONDS := 3.6

var full_text := ""
var party_title := ""

var _full_left := 0.0
var _party_left := 0.0
var _area := Vector2.ZERO
var _full := ShopArt.Part.new(_paint_full)
var _flash := ColorRect.new()
var _rays := ShopArt.Part.new(_paint_rays)
var _card := ShopArt.Part.new(_paint_card)


func _init() -> void:
	_flash.color = Color(1, 0.98, 0.88)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for node: CanvasItem in [_full, _flash, _rays, _card]:
		add_child(node)
		node.hide()


func arrange(layout: ShopLayout) -> void:
	_area = layout.size
	_full.position = Vector2(_area.x / 2.0, layout.floor_top + 30.0)
	_flash.size = _area
	_card.position = Vector2(_area.x / 2.0, _area.y * 0.46)
	_rays.position = _card.position
	_rays.queue_redraw()


func clear() -> void:
	_full_left = 0.0
	_party_left = 0.0
	for node: CanvasItem in [_full, _flash, _rays, _card]:
		node.hide()


## Ketukan berikutnya hanya memperpanjang pesan yang sama.
func show_full(advice: String) -> void:
	if full_text != advice:
		full_text = advice
		_full.queue_redraw()
	if _full_left <= 0.0:
		_full.scale = Vector2.ONE * 0.6
	_full_left = FULL_SECONDS
	_full.show()


func is_full_shown() -> bool:
	return _full_left > 0.0


func celebrate(title: String) -> void:
	_full_left = 0.0
	_full.hide()
	party_title = title
	_party_left = PARTY_SECONDS
	_card.queue_redraw()
	for node: CanvasItem in [_flash, _rays, _card]:
		node.show()


func is_celebrating() -> bool:
	return _party_left > 0.0


func animate(delta: float) -> void:
	if _full_left > 0.0:
		_full_left = maxf(0.0, _full_left - delta)
		_full.scale = _full.scale.move_toward(Vector2.ONE, delta * 5.0)
		_full.modulate.a = minf(1.0, _full_left * 4.0)
		_full.visible = _full_left > 0.0
	if _party_left > 0.0:
		_party_left = maxf(0.0, _party_left - delta)
		var age := PARTY_SECONDS - _party_left
		_flash.color.a = maxf(0.0, 1.0 - age * 1.6)
		_rays.rotation = age * 0.35
		var grow := minf(1.0, age / 0.45)
		_card.scale = Vector2.ONE * (smoothstep(0.0, 0.7, grow) + sin(grow * PI) * 0.2)
		_rays.scale = Vector2.ONE * smoothstep(0.0, 1.0, grow)
		var fade := minf(1.0, _party_left * 2.5)
		_rays.modulate.a = fade
		_card.modulate.a = fade
		if _party_left == 0.0:
			clear()


func _paint_full(ci: ShopBrush) -> void:
	var wide := ShopArt.text_width(full_text, 27) + 36.0
	ShopArt.flat(ci, Rect2(-wide / 2.0, -20, wide, 46), ShopArt.SHADOW, 22)
	ShopArt.block(ci, Rect2(-wide / 2.0, -23, wide, 46), ShopTheme.YELLOW, 22, 3)
	ShopArt.text(ci, full_text, Vector2.ZERO, 27, ShopTheme.INK)


func _paint_rays(ci: ShopBrush) -> void:
	var clear_gold := Color(1.0, 0.82, 0.25, 0.0)
	for i in 14:
		var a := Vector2.from_angle(TAU * i / 14.0)
		var b := Vector2.from_angle(TAU * (i + 0.5) / 14.0)
		ci.draw_polygon(PackedVector2Array([Vector2.ZERO, a * 440.0, b * 440.0]),
				PackedColorArray([Color(1.0, 0.85, 0.3, 0.95), clear_gold, clear_gold]))


func _paint_card(ci: ShopBrush) -> void:
	var wide := maxf(420.0, ShopArt.text_width(party_title, 50) + 80.0)
	ShopArt.block(ci, Rect2(-wide / 2.0, -92, wide, 184), ShopTheme.YELLOW, 28, 5)
	ShopArt.block(ci, Rect2(-wide / 2.0 + 10, -82, wide - 20, 164), ShopTheme.RED, 20, 3, ShopTheme.CREAM)
	ShopArt.text(ci, "Naik kelas!", Vector2(0, -50), 32, ShopTheme.YELLOW)
	ShopArt.text(ci, party_title, Vector2(0, 0), 50, ShopTheme.CREAM)
	ShopArt.text(ci, "Pendapatan 2x lipat", Vector2(0, 50), 30, ShopTheme.CREAM)
	for x in [-1.0, 1.0]:
		ShopArt.shape(ci, ShopArt.star(Vector2(x * wide / 2.0, -84), 34, 15, 5), Color("fff3b0"), 3.0)


## Memudarkan pesan penuh sekarang juga, misalnya karena toko sudah lengang.
func end_full() -> void:
	_full_left = minf(_full_left, 0.25)
