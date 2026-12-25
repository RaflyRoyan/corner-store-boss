class_name Meter
extends Control
## Batang kemajuan sederhana. Angkanya selalu ditulis juga di dekatnya.

var share := 0.0:
	set(value):
		value = clampf(value, 0.0, 1.0)
		if share != value:
			share = value
			queue_redraw()
var fill := ShopTheme.GREEN:
	set(value):
		if fill != value:
			fill = value
			queue_redraw()


func _init(height := 18.0) -> void:
	custom_minimum_size.y = height
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = ShopTheme.CREAM
	box.border_color = ShopTheme.INK
	box.set_border_width_all(2)
	box.set_corner_radius_all(int(size.y / 2.0))
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	if share <= 0.0:
		return
	var inner := StyleBoxFlat.new()
	inner.bg_color = fill
	inner.set_corner_radius_all(int(size.y / 2.0) - 3)
	draw_style_box(inner, Rect2(3, 3, maxf(size.y - 6.0, (size.x - 6.0) * share), size.y - 6.0))
