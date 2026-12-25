class_name ShopIcon
extends Control
## Ikon barang atau peningkatan di atas kotak lembut.

var id := &"":
	set(value):
		if id != value:
			id = value
			queue_redraw()

var _tint: Color


func _init(what: StringName, side := 84.0, tint := ShopTheme.GREEN_SOFT) -> void:
	id = what
	_tint = tint
	custom_minimum_size = Vector2(side, side)
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var ci := ShopBrush.new()
	ShopArt.flat(ci, Rect2(Vector2.ZERO, size), _tint, int(size.x * 0.22))
	var unit := size.x / 84.0
	if Balance.GOODS.has(id):
		ci.draw_set_transform(Vector2(size.x / 2.0, size.y * 0.84), 0.0, Vector2.ONE * unit * 1.45)
		ShopArt.goods(ci, id)
	else:
		ci.draw_set_transform(size / 2.0, 0.0, Vector2.ONE * unit)
		_paint_upgrade(ci)
	ci.paint(self)


func _paint_upgrade(ci: ShopBrush) -> void:
	match id:
		&"kelas":
			ShopArt.block(ci, Rect2(-27, -8, 54, 34), ShopTheme.CREAM, 4, 3)
			ShopArt.block(ci, Rect2(4, 4, 15, 22), Color("dda968"), 3, 2)
			ShopArt.block(ci, Rect2(-20, 3, 18, 14), Color("bfe6f2"), 3, 2)
			for i in 4:
				ShopArt.block(ci, Rect2(-32 + i * 16, -24, 16, 18), ShopTheme.RED if i % 2 == 0 else ShopTheme.CREAM, 5, 2.5)
		&"kasir":
			ShopArt.block(ci, Rect2(-27, 14, 54, 14), Color("3b4a57"), 4)
			ShopArt.block(ci, Rect2(-25, -27, 50, 38), Color("26323c"), 7)
			ShopArt.flat(ci, Rect2(-19, -21, 38, 26), Color("7be0b0"), 3)
			ShopArt.shape(ci, PackedVector2Array([Vector2(5, -30), Vector2(-13, -6), Vector2(-2, -6), Vector2(-6, 14),
					Vector2(13, -13), Vector2(2, -13)]), ShopTheme.YELLOW, 2.5)
		&"meja":
			ShopArt.block(ci, Rect2(-30, -4, 60, 30), ShopTheme.GREEN, 5, 3)
			ShopArt.block(ci, Rect2(-33, -12, 66, 12), Color("dda968"), 4, 3)
			ShopArt.block(ci, Rect2(-8, -28, 30, 16), Color("e0705c"), 4)
			ShopArt.block(ci, Rect2(-20, 5, 40, 14), ShopTheme.YELLOW, 4, 2)
		&"promosi":
			ShopArt.block(ci, Rect2(-8, 6, 10, 20), Color("4b5a66"), 3, 2)
			ShopArt.block(ci, Rect2(-28, -10, 16, 20), Color("e2574c"), 5)
			ShopArt.shape(ci, PackedVector2Array([Vector2(-14, -10), Vector2(16, -25), Vector2(16, 25), Vector2(-14, 10)]), ShopTheme.YELLOW)
			ShopArt.oval(ci, Vector2(16, 0), Vector2(6, 25), Color("e2574c"))
			for angle in [-0.5, 0.0, 0.5]:
				ci.draw_line(Vector2(16, 0) + Vector2.from_angle(angle) * 12.0, Vector2(16, 0) + Vector2.from_angle(angle) * 20.0, ShopArt.LINE, 3.5)
		&"karyawan":
			ShopArt.oval(ci, Vector2(0, 25), Vector2(24, 16), ShopTheme.GREEN)
			ShopArt.block(ci, Rect2(-11, 10, 22, 20), ShopTheme.CREAM, 4, 2)
			ShopArt.oval(ci, Vector2(0, -8), Vector2(18, 18), ShopLook.SKINS[1])
			ShopArt.block(ci, Rect2(-19, -28, 38, 14), ShopTheme.RED, 7)
			ShopArt.block(ci, Rect2(0, -18, 26, 6), ShopTheme.RED, 3)
			for x in [-6.0, 7.0]:
				ci.draw_circle(Vector2(x, -6), 2.4, ShopArt.LINE)
			ci.draw_arc(Vector2(0, -2), 7, 0.4, PI - 0.4, 10, ShopArt.LINE, 2.5)
		&"perluasan":
			ShopArt.block(ci, Rect2(-22, -8, 44, 34), ShopTheme.CREAM, 3)
			ShopArt.shape(ci, PackedVector2Array([Vector2(-30, -8), Vector2(-20, -28), Vector2(20, -28), Vector2(30, -8)]), ShopTheme.RED)
			ShopArt.block(ci, Rect2(-8, 4, 16, 22), Color("8a5630"), 2, 2)
			for side in [-1.0, 1.0]:
				ShopArt.shape(ci, PackedVector2Array([Vector2(side * 39, 9), Vector2(side * 27, -1), Vector2(side * 27, 19)]), ShopTheme.YELLOW, 2.5)
		&"keranjang":
			ci.draw_arc(Vector2(0, -4), 21, PI, TAU, 20, ShopArt.LINE, 8.0)
			ci.draw_arc(Vector2(0, -4), 21, PI, TAU, 20, Color("5cc79a"), 4.0)
			ShopArt.shape(ci, PackedVector2Array([Vector2(-31, -6), Vector2(31, -6), Vector2(23, 27), Vector2(-23, 27)]), Color("3fa37a"))
			for x in [-12.0, 0.0, 12.0]:
				ci.draw_line(Vector2(x, 2), Vector2(x * 0.85, 20), ShopTheme.CREAM, 4.0)
		&"pesta":
			ShopArt.shape(ci, ShopArt.star(Vector2.ZERO, 33, 15, 5), ShopTheme.YELLOW, 3.0)
			for spot: Array in [[Vector2(-27, 18), 0], [Vector2(27, 18), 2], [Vector2(-28, -22), 3], [Vector2(28, -22), 4]]:
				ShopArt.oval(ci, spot[0], Vector2(5, 5), ShopBackdrop.FLAGS[spot[1]], 2.0)
		&"penjaga":
			ShopArt.oval(ci, Vector2.ZERO, Vector2(32, 32), Color("22384a"))
			ci.draw_circle(Vector2(-3, 0), 20, Color("ffe08a"))
			ci.draw_circle(Vector2(6, -6), 17, Color("22384a"))
			for spot in [Vector2(15, -12), Vector2(19, 8)]:
				ci.draw_colored_polygon(ShopArt.star(spot, 5, 2, 4), Color("ffe08a"))
