class_name ShopBackdrop
extends Node2D
## Latar toko: dinding, lantai, lampu, papan nama, dan hiasan Mode Ramai.
## Digambar ulang hanya saat kelas, ukuran, atau hiasannya berubah.

const FLAGS: Array[Color] = [Color("e2574c"), Color("ffd35c"), Color("2f9c6e"), Color("3f8fc9"), Color("ee8a55")]
const SIGN_WIDE := 318.0

var _layout: ShopLayout
var _style: ShopStyle
var _title := ""
var _party_level := 0
var _guard_level := 0
var _rush := 0.0
var _rush_on := false
var _time := 0.0
var _base := ShopArt.Part.new(_paint_base)
var _sign := ShopArt.Part.new(_paint_sign)
var _party := Node2D.new()
var _glow := ShopArt.Part.new(_paint_glow)
var _garland := ShopArt.Part.new(_paint_garland)
var _bulbs: Array[ShopArt.Part] = []
var _banner := ShopArt.Part.new(_paint_banner)


func _init() -> void:
	add_child(_base)
	add_child(_sign)
	add_child(_party)
	_party.add_child(_glow)
	_party.add_child(_garland)
	for i in 2:
		_bulbs.append(ShopArt.Part.new(_paint_bulbs.bind(i)))
		_party.add_child(_bulbs[i])
	_party.add_child(_banner)
	_party.hide()


func arrange(layout: ShopLayout, style: ShopStyle, title: String) -> void:
	_layout = layout
	_style = style
	_title = title
	_sign.position = Vector2(layout.size.x / 2.0, layout.strip_bottom * 0.5)
	_banner.position = _sign.position
	for part: CanvasItem in [_base, _sign, _glow, _garland, _bulbs[0], _bulbs[1], _banner]:
		part.queue_redraw()


## Bola disko untuk Pesta dan kamera untuk Penjaga malam.
func show_extras(party_level: int, guard_level: int) -> void:
	if signi(party_level) != signi(_party_level) or signi(guard_level) != signi(_guard_level):
		_party_level = party_level
		_guard_level = guard_level
		_base.queue_redraw()


func party_point() -> Vector2:
	return Vector2(_layout.size.x * 0.24, _layout.strip_bottom * 0.5)


func guard_point() -> Vector2:
	return Vector2(_layout.size.x - 76.0, _layout.strip_bottom * 0.5)


func set_rush(value: bool, instant := false) -> void:
	_rush_on = value
	if instant:
		_rush = 1.0 if value else 0.0
		_apply_rush()


func animate(delta: float) -> void:
	_time += delta
	var target := 1.0 if _rush_on else 0.0
	if _rush != target:
		_rush = move_toward(_rush, target, delta * 2.5)
		_apply_rush()
	if _party.visible:
		# Lampu bergantian lembut, satu putaran sekitar dua detik.
		var wave := sin(_time * 3.0) * 0.5 + 0.5
		_bulbs[0].modulate.a = 0.45 + wave * 0.55
		_bulbs[1].modulate.a = 1.0 - wave * 0.55
		_banner.rotation = sin(_time * 2.0) * 0.015


func _apply_rush() -> void:
	_party.visible = _rush > 0.0
	_party.modulate.a = _rush
	_sign.visible = _rush < 1.0
	_garland.position.y = (1.0 - _rush) * -40.0
	_banner.scale = Vector2.ONE * (_rush + sin(_rush * PI) * 0.25)


# --- Gambar ---

func _paint_base(ci: ShopBrush) -> void:
	if _layout == null:
		return
	_paint_wall(ci)
	_paint_floor(ci)
	_paint_lamps(ci)
	if _party_level > 0:
		_paint_disco(ci, party_point())
	if _guard_level > 0:
		_paint_guard(ci, guard_point())


func _paint_wall(ci: ShopBrush) -> void:
	var wide := _layout.size.x
	var top := _layout.floor_top
	ci.draw_rect(Rect2(0, 0, wide, top), _style.wall)
	match _style.index:
		0:
			for i in 12:
				var x := wide * i / 12.0
				if i % 2 == 0:
					ci.draw_rect(Rect2(x, 0, wide / 12.0, top), _style.wall_alt)
				ci.draw_line(Vector2(x, 0), Vector2(x, top), _style.wall_line, 2.0)
		1:
			# Tembok bercat dengan lis dan keramik kecil.
			for row in 3:
				for column in 19:
					var at := Vector2(wide * (column + (row % 2) * 0.5) / 18.0, 8.0 + row * 20.0)
					ci.draw_colored_polygon(ShopArt.star(at, 5, 2, 4), _style.wall_line)
			ci.draw_rect(Rect2(0, _layout.strip_bottom - 9, wide, 6), _style.base)
		2:
			# Garis merek biru dan merah sepanjang dinding.
			ci.draw_rect(Rect2(0, 0, wide, _layout.strip_bottom - 5), Color("2465b4"))
			ci.draw_rect(Rect2(0, _layout.strip_bottom - 14, wide, 8), Color("e8463c"))
			ci.draw_rect(Rect2(0, _layout.strip_bottom - 6, wide, 3), Color("ffffff"))
			for i in 7:
				ci.draw_line(Vector2(wide * i / 6.0, _layout.strip_bottom), Vector2(wide * i / 6.0, top), _style.wall_line, 2.0)
		3:
			# Pilar emas dan motif belah ketupat.
			for row in ceili(top / 34.0):
				for column in 22:
					var at := Vector2(wide * (column + (row % 2) * 0.5) / 21.0, row * 34.0)
					ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -13), at + Vector2(11, 0), at + Vector2(0, 13), at + Vector2(-11, 0)]), _style.wall_alt)
			ci.draw_rect(Rect2(0, _layout.strip_bottom - 8, wide, 4), Color("f2c14e"))
			ci.draw_rect(Rect2(0, _layout.strip_bottom - 3, wide, 2), Color("a8761c"))
	var shade := Color(0.25, 0.13, 0.05, 0.32)
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(wide, 0), Vector2(wide, 18), Vector2(0, 18)]),
			PackedColorArray([shade, shade, Color(shade, 0), Color(shade, 0)]))
	ci.draw_rect(Rect2(0, top - 26, wide, 30), _style.base)
	ci.draw_rect(Rect2(0, top - 28, wide, 4), _style.base_top)


## Lantai dengan garis menyatu ke belakang; bahannya berbeda untuk setiap kelas.
func _paint_floor(ci: ShopBrush) -> void:
	var wide := _layout.size.x
	var top := _layout.floor_top
	var tall := _layout.size.y - top
	var center := wide / 2.0
	var tile: float = [80.0, 52.0, 130.0, 104.0][_style.index]
	var rows: int = [6, 9, 4, 5][_style.index]
	var columns := ceili(wide / tile / 0.78) + 2
	columns += columns % 2
	for row in rows:
		var y0 := top + tall * pow(float(row) / rows, 1.35)
		var y1 := top + tall * pow(float(row + 1) / rows, 1.35)
		var s0 := lerpf(0.78, 1.12, (y0 - top) / tall)
		var s1 := lerpf(0.78, 1.12, (y1 - top) / tall)
		for column in columns:
			var a := (column - columns / 2.0) * tile
			var b := a + tile
			if center + b * s0 < 0.0 or center + a * s0 > wide:
				continue
			var light := (row + column) % 2 == 0
			ci.draw_colored_polygon(PackedVector2Array([Vector2(center + a * s0, y0), Vector2(center + b * s0, y0),
					Vector2(center + b * s1, y1), Vector2(center + a * s1, y1)]), _style.floor_a if light else _style.floor_b)
			var middle := Vector2(center + (a + b) / 2.0 * (s0 + s1) / 2.0, (y0 + y1) / 2.0)
			if light and _style.index in [0, 3]:
				var reach := Vector2(tile * s0, y1 - y0) * 0.2
				ci.draw_colored_polygon(PackedVector2Array([middle + Vector2(0, -reach.y), middle + Vector2(reach.x, 0),
						middle + Vector2(0, reach.y), middle + Vector2(-reach.x, 0)]), _style.floor_mark)
			elif light and _style.index == 2:
				# Kilau lantai mengilap.
				ci.draw_line(middle + Vector2(-tile * 0.22, 5), middle + Vector2(tile * 0.05, -7), Color.WHITE, 4.0)
				ci.draw_line(middle + Vector2(-tile * 0.02, 7), middle + Vector2(tile * 0.14, 0), Color.WHITE, 3.0)
	if _style.index == 3:
		# Karpet merah di lorong.
		var y := _layout.aisle + 14.0
		ci.draw_rect(Rect2(0, y - 22, wide, 44), Color("f2c14e"))
		ci.draw_rect(Rect2(0, y - 18, wide, 36), Color("a3283a"))
	ci.draw_rect(Rect2(0, top, wide, 5), _style.base.darkened(0.25))
	ci.draw_polygon(PackedVector2Array([Vector2(0, top + 5), Vector2(wide, top + 5), Vector2(wide, top + 26), Vector2(0, top + 26)]),
			PackedColorArray([ShopArt.SHADOW, ShopArt.SHADOW, Color(ShopArt.SHADOW, 0), Color(ShopArt.SHADOW, 0)]))
	# Cahaya dari kedua pintu.
	for side in [0.0, 1.0]:
		var x: float = side * wide
		var into := 1.0 if side == 0.0 else -1.0
		var y := _layout.aisle + 14.0
		var bright := Color(1, 0.98, 0.85, 0.8)
		var points := PackedVector2Array([Vector2(x, y - 34), Vector2(x + into * 120, y - 8), Vector2(x + into * 120, y + 22), Vector2(x, y + 40)])
		ci.draw_polygon(points, PackedColorArray([bright, Color(bright, 0), Color(bright, 0), bright]))


func _paint_lamps(ci: ShopBrush) -> void:
	var wide := _layout.size.x
	var warm: Color = [Color(1, 0.86, 0.45, 0.5), Color(1, 1, 0.9, 0.35), Color(1, 1, 1, 0.55), Color(1, 0.85, 0.5, 0.45)][_style.index]
	for x: float in [0.12, 0.88]:
		var at := Vector2(wide * x, 0)
		var light := PackedVector2Array([at + Vector2(-16, 14), at + Vector2(16, 14), at + Vector2(90, _layout.floor_top), at + Vector2(-90, _layout.floor_top)])
		ci.draw_polygon(light, PackedColorArray([warm, warm, Color(warm, 0), Color(warm, 0)]))


func _paint_disco(ci: ShopBrush, at: Vector2) -> void:
	var radius := minf(17.0, _layout.strip_bottom * 0.3)
	ci.draw_line(Vector2(at.x, 0), at, ShopArt.LINE, 2.5)
	ShopArt.oval(ci, at, Vector2(radius, radius), Color("b8c7e0"))
	for i in 5:
		var y := (i - 2) * radius * 0.36
		var half := sqrt(maxf(0.0, radius * radius - y * y)) * 0.86
		for k in 4:
			ci.draw_rect(Rect2(at.x + lerpf(-half, half, k / 4.0), at.y + y - 2.0, half * 0.4, radius * 0.24), FLAGS[(i + k * 2) % FLAGS.size()].lightened(0.35))


func _paint_guard(ci: ShopBrush, at: Vector2) -> void:
	ShopArt.block(ci, Rect2(at.x - 58, at.y - 17, 116, 34), Color("22384a"), 8)
	ShopArt.text(ci, "24 JAM", at + Vector2(10, 0), 24, Color("ffe08a"))
	# Bulan sabit.
	ci.draw_circle(at + Vector2(-43, 0), 9, Color("ffe08a"))
	ci.draw_circle(at + Vector2(-39, -3), 8, Color("22384a"))


func _paint_sign(ci: ShopBrush) -> void:
	if _layout == null:
		return
	var tall := _layout.strip_bottom - 10.0
	var board := Rect2(-SIGN_WIDE / 2.0, -tall / 2.0, SIGN_WIDE, tall - 4.0)
	match _style.index:
		0:
			# Papan kayu digantung tali.
			for x in [-110.0, 110.0]:
				ci.draw_line(Vector2(x, -tall), Vector2(x, 0), Color("6b4a34"), 4.0)
			ShopArt.block(ci, board, _style.sign_fill, 6, 3)
			for y in [0.33, 0.66]:
				ci.draw_line(board.position + Vector2(8, board.size.y * y), board.position + Vector2(SIGN_WIDE - 8, board.size.y * y), Color("74441f"), 2.0)
		1:
			ShopArt.block(ci, board, Color("ffd35c"), 14, 3)
			ShopArt.block(ci, board.grow(-5), _style.sign_fill, 10, 2)
		2:
			# Kotak lampu putih.
			ShopArt.flat(ci, board.grow(7), Color(1, 1, 1, 0.35), 12)
			ShopArt.block(ci, board, Color.WHITE, 8, 3, Color("e8463c"))
		3:
			ShopArt.flat(ci, board.grow(8), Color(1, 0.8, 0.3, 0.35), 16)
			ShopArt.block(ci, board, _style.sign_fill, 12, 4, Color("f2c14e"))
			for i in 15:
				for y in [board.position.y + 1.0, board.end.y - 1.0]:
					ci.draw_circle(Vector2(lerpf(board.position.x + 12, board.end.x - 12, i / 14.0), y), 3.6, Color("fff3b0"))
	ShopArt.text(ci, _title.to_upper(), Vector2(0, -2), 28 if tall < 50 else 32, Color("1f58a0") if _style.index == 2 else _style.sign_text)


func _paint_glow(ci: ShopBrush) -> void:
	if _layout == null:
		return
	var wide := _layout.size.x
	var top := _layout.floor_top
	var warm := Color(1.0, 0.66, 0.1, 0.42)
	ci.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(wide, 0), Vector2(wide, top), Vector2(0, top)]),
			PackedColorArray([warm, warm, Color(warm, 0.12), Color(warm, 0.12)]))
	var warm_floor := Color(1.0, 0.72, 0.15, 0.5)
	ci.draw_polygon(PackedVector2Array([Vector2(0, top), Vector2(wide, top), _layout.size, Vector2(0, _layout.size.y)]),
			PackedColorArray([warm_floor, warm_floor, Color(warm_floor, 0.12), Color(warm_floor, 0.12)]))


func _wire(x: float) -> float:
	# Tali melengkung di antara empat paku.
	var t := fposmod(x / _layout.size.x * 3.0, 1.0)
	return 3.0 + sin(t * PI) * 13.0


## Tali kedua di kaki rak, di bawah semua tulisan.
func _low_wire(x: float) -> float:
	return _layout.floor_top - 4.0 + sin(fposmod(x / _layout.size.x * 6.0, 1.0) * PI) * 12.0


func _paint_garland(ci: ShopBrush) -> void:
	if _layout == null:
		return
	var line := PackedVector2Array()
	for i in 37:
		var x := _layout.size.x * i / 36.0
		line.append(Vector2(x, _wire(x)))
	ci.draw_polyline(line, ShopArt.LINE, 2.5)
	for i in 37:
		line[i].y = _low_wire(line[i].x)
	ci.draw_polyline(line, ShopArt.LINE, 2.5)
	for i in 18:
		var x := _layout.size.x * (i + 0.5) / 18.0
		var y := _wire(x)
		ShopArt.shape(ci, PackedVector2Array([Vector2(x - 12, y), Vector2(x + 12, y), Vector2(x, y + 22)]), FLAGS[i % FLAGS.size()], 2.0)


func _paint_bulbs(ci: ShopBrush, group: int) -> void:
	if _layout == null:
		return
	for i in range(group, 13, 2):
		var x := _layout.size.x * i / 12.0
		var at := Vector2(x, _wire(x) + 8.0)
		ci.draw_circle(at, 14.0, Color(1.0, 0.85, 0.3, 0.35))
		ShopArt.oval(ci, at, Vector2(6, 7.5), Color("fff3b0"), 2.0)
	for i in range(group, 25, 2):
		var x := _layout.size.x * i / 24.0
		var at := Vector2(x, _low_wire(x) + 6.0)
		var color := FLAGS[i % FLAGS.size()].lightened(0.25)
		ci.draw_circle(at, 13.0, Color(color, 0.4))
		ShopArt.oval(ci, at, Vector2(6.5, 7.5), color, 2.0)


func _paint_banner(ci: ShopBrush) -> void:
	ShopArt.block(ci, Rect2(-134, -20, 268, 42), ShopTheme.RED, 10, 3)
	ShopArt.block(ci, Rect2(-128, -15, 256, 32), ShopTheme.RED, 7, 2, ShopTheme.YELLOW)
	ShopArt.text(ci, "MODE RAMAI", Vector2(0, 1), 28, ShopTheme.CREAM)
	for x in [-113.0, 113.0]:
		ci.draw_colored_polygon(ShopArt.star(Vector2(x, 1), 10, 4.5, 5), ShopTheme.YELLOW)
