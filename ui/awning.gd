class_name Awning
extends Control
## Kanopi bergaris di tepi atas toko. Ikut menutup area di belakang kamera depan.

const STRIPES := 10
const DROP := 16.0


func _draw() -> void:
	var width := size.x / STRIPES
	for i in STRIPES:
		var color := ShopTheme.RED if i % 2 == 0 else ShopTheme.CREAM
		draw_rect(Rect2(i * width, 0, width + 0.5, size.y - DROP), color)
		# Ujung kain membulat.
		var points := PackedVector2Array([Vector2(i * width, size.y - DROP)])
		for step in 13:
			var angle := PI * step / 12.0
			points.append(Vector2((i + 0.5 - cos(angle) * 0.5) * width, size.y - DROP + sin(angle) * DROP))
		draw_colored_polygon(points, color)
