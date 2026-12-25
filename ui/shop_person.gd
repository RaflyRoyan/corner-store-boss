class_name ShopPerson
extends Node2D
## Satu orang: posisi node adalah telapak kakinya. Anggota badan digambar sekali
## lalu hanya digerakkan, sehingga banyak orang tetap ringan.

enum Mood { HAPPY, NEUTRAL }

const CHEEK := Color("e8705c", 0.45)

var look := ShopLook.new()
var mood := Mood.HAPPY
## Yang dibawa: "", keranjang, kresek, atau toa.
var held := &""
var cheering := false

var _face := 0
var _blink := false
var _blink_left := 1.0
var _time := 0.0
var _phase := 0.0
var _speed := 0.0
var _reach_left := 0.0

## Barang bawaan sama untuk semua orang.
static var _shared := {}

var _shadow := ShopArt.Part.new(_paint_shadow)
var _rig := Node2D.new()
var _legs: Array[ShopArt.Part] = []
var _arms: Array[ShopArt.Part] = []
var _upper := Node2D.new()
var _body := ShopArt.Part.new(_paint_body)
var _head := ShopArt.Part.new(_paint_head, Vector2(0, -42))
var _held := ShopArt.Part.new(_paint_held)


func _init() -> void:
	add_child(_shadow)
	add_child(_rig)
	for side in [-1.0, 1.0]:
		var leg := ShopArt.Part.new(_paint_leg, Vector2(7 * side, -28))
		_legs.append(leg)
		_rig.add_child(leg)
	_upper.position = Vector2(0, -28)
	_rig.add_child(_upper)
	for side in [-1.0, 1.0]:
		_arms.append(ShopArt.Part.new(_paint_arm))
	_upper.add_child(_arms[0])
	_upper.add_child(_body)
	_upper.add_child(_head)
	_upper.add_child(_held)
	_upper.add_child(_arms[1])
	_held.cache = _shared


## Menyiapkan orang (baru atau bekas) dengan penampilan `new_look`.
func dress_up(new_look: ShopLook, size_scale: float) -> void:
	look = new_look
	scale = Vector2.ONE * size_scale * look.height
	mood = Mood.HAPPY
	held = &""
	cheering = false
	_face = 0
	_blink = false
	_speed = 0.0
	_reach_left = 0.0
	modulate = Color.WHITE
	for i in 2:
		_legs[i].position.x = (i * 2 - 1) * 7.0 * look.width
		_legs[i].scale.x = 1.0 if i == 1 else -1.0
		_arms[i].position = Vector2((i * 2 - 1) * 15.0 * look.width, -33)
		_arms[i].rotation = 0.0
	var keys := {_shadow: &"bayangan", _body: &"badan", _legs[0]: &"kaki", _legs[1]: &"kaki", _arms[0]: &"lengan", _arms[1]: &"lengan"}
	for part: ShopArt.Part in keys:
		part.cache = look.art
		part.key = keys[part]
		part.queue_redraw()
	_head.cache = look.art
	_redraw_head()
	_redraw_held()


func set_mood(value: Mood) -> void:
	if mood != value:
		mood = value
		_redraw_head()


func set_held(value: StringName) -> void:
	if held != value:
		held = value
		_redraw_held()


func face(direction: int) -> void:
	if _face != direction:
		_face = direction
		_redraw_head()


## Mengangkat tangan sebentar ke rak atau mesin kasir.
func reach() -> void:
	_reach_left = 0.3


## Pose tetap untuk dicetak: `phase` adalah langkah kaki, `walking` 0 sampai 1.
func pose(phase: float, walking: float) -> void:
	_time = 0.0
	_phase = phase
	_speed = 160.0 * walking
	animate(0.0)


## Menggabungkan semua bagian menjadi satu gambar, tanpa skala orangnya.
func flatten() -> ShopBrush:
	var brush := ShopBrush.new()
	_flatten_into(brush, self, Transform2D.IDENTITY)
	return brush


func _flatten_into(brush: ShopBrush, node: Node, where: Transform2D) -> void:
	for child: Node2D in node.get_children():
		var there := where * child.transform
		if child is ShopArt.Part:
			brush.stamp(child.brush(), there)
		_flatten_into(brush, child, there)


## Menggerakkan orang selama `delta` detik.
func animate(delta: float) -> void:
	_time += delta
	var walking := clampf(_speed / 160.0, 0.0, 1.0)
	var swing := sin(_phase) * walking
	var idle := sin(_time * 2.6)
	_legs[0].rotation = swing * 0.62
	_legs[1].rotation = -swing * 0.62
	_legs[0].position.y = -28.0 - maxf(0.0, -cos(_phase)) * 4.0 * walking
	_legs[1].position.y = -28.0 - maxf(0.0, cos(_phase)) * 4.0 * walking
	var hop := absf(sin(_time * 5.0)) * 5.0 if cheering and walking < 0.2 else 0.0
	_upper.position.y = -28.0 - absf(cos(_phase)) * 3.0 * walking - hop - idle * 0.7
	_upper.rotation = clampf(_face * walking * 0.07, -0.07, 0.07)
	_head.rotation = idle * 0.025 - swing * 0.05
	var lift := 0.0
	if _reach_left > 0.0:
		_reach_left -= delta
		lift = sin(clampf(_reach_left / 0.3, 0.0, 1.0) * PI) * 2.2
	if held == &"toa":
		_arms[0].rotation = 0.14 + maxf(0.0, idle) * 2.4
		_arms[1].rotation = -2.1
	else:
		_arms[0].rotation = -swing * 0.7 + 0.14
		_arms[1].rotation = swing * (0.7 if held == &"" else 0.25) - 0.14 - lift
	if held == &"keranjang" or held == &"kresek":
		_held.rotation = swing * 0.12
	else:
		_held.rotation = 0.0
	_blink_left -= delta
	if _blink_left <= 0.0:
		_blink = not _blink
		_blink_left = 0.12 if _blink else 1.6 + fposmod(_time * 7.3, 1.9)
		_redraw_head()


func _redraw_head() -> void:
	_head.key = mood * 6 + (_face + 1) * 2 + int(_blink)
	_head.queue_redraw()


func _redraw_held() -> void:
	_held.key = held
	_held.queue_redraw()


# --- Gambar ---

func _paint_shadow(ci: ShopBrush) -> void:
	ShopArt.oval(ci, Vector2(0, -1), Vector2(25 * look.width, 7.5), ShopArt.SHADOW, 0.0)


func _paint_leg(ci: ShopBrush) -> void:
	if look.dress:
		ShopArt.limb(ci, Vector2(0, 8), Vector2(0, 20), 7, look.skin)
	elif look.pattern == &"seragam":
		ShopArt.limb(ci, Vector2.ZERO, Vector2(0, 19), 8, look.skin)
		ShopArt.limb(ci, Vector2.ZERO, Vector2(0, 7), 11, look.bottom)
	else:
		var trousers := Color("3b5273") if look.pattern == &"celemek" else look.bottom
		ShopArt.limb(ci, Vector2.ZERO, Vector2(0, 18), 10, trousers)
	ShopArt.block(ci, Rect2(-6, 19, 16, 9), Color("f4ead2") if look.pattern == &"seragam" else Color("6b4a34"), 4, 2)


func _paint_arm(ci: ShopBrush) -> void:
	var long_sleeve := look.style == &"hijab" or look.pattern == &"batik"
	ShopArt.limb(ci, Vector2(0, 2), Vector2(0, 24), 7.5, look.skin)
	ShopArt.limb(ci, Vector2(0, 2), Vector2(0, 17 if long_sleeve else 9), 9.5, look.top)


func _paint_body(ci: ShopBrush) -> void:
	var w := look.width
	var hem := 21.0 if look.dress else 4.0
	var side := 23.0 * w if look.dress else 17.0 * w
	var outline := ShopArt.smooth(PackedVector2Array([
		Vector2(-15 * w, -33), Vector2(-8 * w, -41), Vector2(8 * w, -41), Vector2(15 * w, -33),
		Vector2(17.5 * w, -12), Vector2(side, hem - 3), Vector2(side * 0.6, hem + 2),
		Vector2(-side * 0.6, hem + 2), Vector2(-side, hem - 3), Vector2(-17.5 * w, -12)]), 4)
	ShopArt.shape(ci, outline, look.top)
	match look.pattern:
		&"garis":
			for y in range(-30, int(hem), 9):
				var reach_x := 14.5 * w + (y + 33) * 0.07
				ci.draw_line(Vector2(-reach_x, y), Vector2(reach_x, y), look.accent, 3.5)
		&"kancing":
			ci.draw_line(Vector2(0, -38), Vector2(0, hem), look.top.darkened(0.3), 2.0)
			for y in range(-31, int(hem) - 2, 9):
				ci.draw_circle(Vector2(3.5, y), 1.7, look.accent, true, -1.0, true)
			ShopArt.shape(ci, PackedVector2Array([Vector2(-8, -41), Vector2(0, -36), Vector2(-7, -31)]), look.accent, 1.5)
			ShopArt.shape(ci, PackedVector2Array([Vector2(8, -41), Vector2(7, -31), Vector2(0, -36)]), look.accent, 1.5)
		&"batik":
			var motif := look.top.lightened(0.55)
			for row in range(0, 6 if look.dress else 4):
				for column in [-1, 0, 1]:
					var at := Vector2((column + (row % 2) * 0.5 - 0.25) * 11.0 * w, -31 + row * 9)
					ShopArt.shape(ci, PackedVector2Array([at + Vector2(0, -3.6), at + Vector2(3.6, 0),
							at + Vector2(0, 3.6), at + Vector2(-3.6, 0)]), motif, 0.0)
		&"seragam":
			ShopArt.flat(ci, Rect2(-16 * w, -5, 32 * w, 8), look.bottom)
			ShopArt.shape(ci, PackedVector2Array([Vector2(-4, -39), Vector2(4, -39), Vector2(2, -30), Vector2(5, -18),
					Vector2(0, -13), Vector2(-5, -18), Vector2(-2, -30)]), look.bottom, 1.5)
		&"celemek":
			for x in [-1.0, 1.0]:
				ci.draw_line(Vector2(x * 8, -28), Vector2(x * 9 * w, -40), look.bottom.darkened(0.2), 4.0, true)
			ShopArt.block(ci, Rect2(-12 * w, -29, 24 * w, 32), look.bottom, 5, 2)
			ShopArt.block(ci, Rect2(-7, -13, 14, 10), look.bottom.lightened(0.25), 3, 2)
		_:
			ShopArt.flat(ci, Rect2(4, -28, 8, 9), look.top.darkened(0.16), 2)


func _paint_held(ci: ShopBrush) -> void:
	match held:
		&"keranjang":
			ci.draw_arc(Vector2(23, -4), 9, PI, TAU, 12, ShopArt.LINE, 3.0, true)
			ShopArt.shape(ci, PackedVector2Array([Vector2(10, -4), Vector2(36, -4), Vector2(33, 13), Vector2(13, 13)]),
					Color("3fa37a"))
			ci.draw_line(Vector2(12, 3), Vector2(34, 3), Color("cdeedd"), 2.0)
		&"kresek":
			# Kantong kresek belang merah putih.
			ci.draw_arc(Vector2(23, -8), 6, PI, TAU, 10, ShopArt.LINE, 3.0, true)
			ShopArt.shape(ci, ShopArt.smooth(PackedVector2Array([Vector2(14, -9), Vector2(32, -9), Vector2(37, 12),
					Vector2(23, 16), Vector2(9, 12)]), 4), Color("fffdf6"))
			for x in [17, 23, 29]:
				ci.draw_line(Vector2(x, -6), Vector2(x + (x - 23) * 0.35, 12), Color("e2574c"), 3.0)
		&"toa":
			ShopArt.block(ci, Rect2(28, -55, 13, 12), Color("4b5a66"), 3, 2)
			ShopArt.shape(ci, PackedVector2Array([Vector2(40, -55), Vector2(62, -67), Vector2(62, -31), Vector2(40, -43)]), ShopTheme.YELLOW)
			ShopArt.oval(ci, Vector2(62, -49), Vector2(5, 18), Color("e2574c"))


## Titik (0, 0) adalah leher; pusat kepala di (0, -17).
func _paint_head(ci: ShopBrush) -> void:
	var veil := look.style == &"hijab"
	match look.style:
		&"panjang":
			# Dua helai di samping wajah; dagu tetap terlihat.
			for x in [-1.0, 1.0]:
				ShopArt.shape(ci, ShopArt.smooth(PackedVector2Array([Vector2(x * 14, -36), Vector2(x * 26, -24),
						Vector2(x * 29, 2), Vector2(x * 24, 11), Vector2(x * 16, 4), Vector2(x * 17, -14)]), 4), look.hair)
		&"kuncir":
			for x in [-1.0, 1.0]:
				ShopArt.oval(ci, Vector2(x * 27, -17), Vector2(7, 12), look.hair)
				ci.draw_circle(Vector2(x * 22, -24), 3.5, look.accent if look.pattern != &"seragam" else look.bottom, true, -1.0, true)
		&"konde":
			ShopArt.oval(ci, Vector2(0, -44), Vector2(11, 9), look.hair)
			ci.draw_circle(Vector2(6, -46), 2.8, ShopTheme.YELLOW, true, -1.0, true)
		&"hijab":
			ShopArt.shape(ci, ShopArt.smooth(PackedVector2Array([Vector2(0, -44), Vector2(21, -36), Vector2(27, -17),
					Vector2(25, 2), Vector2(17, 14), Vector2(0, 19), Vector2(-17, 14), Vector2(-25, 2), Vector2(-27, -17),
					Vector2(-21, -36)]), 4), look.accent)
	if veil:
		ShopArt.oval(ci, Vector2(_face * 2.5, -17), Vector2(18.5, 18), look.skin, 2.0)
		ci.draw_arc(Vector2(_face * 2.5, -7), 19, 0.45, PI - 0.45, 14, look.accent.darkened(0.25), 2.5, true)
	else:
		for x in [-1.0, 1.0]:
			ShopArt.oval(ci, Vector2(x * 22.5 - _face * 2, -15), Vector2(5, 6), look.skin, 2.0)
		ShopArt.oval(ci, Vector2(0, -17), Vector2(23, 21), look.skin)
	_paint_features(ci, _face * 5.0, 0.8 if veil else 1.0)
	_paint_hair_front(ci)


func _paint_features(ci: ShopBrush, x: float, spread: float) -> void:
	var eye := 8.5 * spread
	for side in [-1.0, 1.0]:
		var at := Vector2(x + side * eye, -17)
		ci.draw_circle(Vector2(x + side * 13.0 * spread, -9.5), 4.0, CHEEK, true, -1.0, true)
		if _blink:
			ci.draw_line(at + Vector2(-3.5, 1), at + Vector2(3.5, 1), ShopTheme.INK, 2.5, true)
		else:
			ShopArt.oval(ci, at, Vector2(3.5, 4.6), Color("241812"), 0.0)
			ci.draw_circle(at + Vector2(1, -1.7), 1.5, Color.WHITE, true, -1.0, true)
		var brow := Vector2(x + side * eye, -25)
		var hair := look.hair if look.style != &"hijab" else ShopTheme.INK
		ci.draw_line(brow + Vector2(side * 4.5, 0.0), brow + Vector2(-side * 3.5, 0.0), hair.darkened(0.15),
				2.4, true)
		if look.glasses:
			ci.draw_arc(at, 7.0, 0, TAU, 18, Color("5a4a7a"), 2.2, true)
	if look.glasses:
		ci.draw_line(Vector2(x - 2, -17), Vector2(x + 2, -17), Color("5a4a7a"), 2.2)
	ci.draw_arc(Vector2(x * 1.3, -12.5), 2.2, 0.2, PI - 0.2, 6, look.skin.darkened(0.35), 2.0, true)
	if look.mustache:
		ShopArt.shape(ci, ShopArt.smooth(PackedVector2Array([Vector2(x, -10), Vector2(x + 9, -7), Vector2(x + 4, -5.5),
				Vector2(x, -7), Vector2(x - 4, -5.5), Vector2(x - 9, -7)]), 3), look.hair, 1.0)
	var mouth := Vector2(x, -5 if not look.mustache else -3)
	match mood:
		Mood.HAPPY:
			var smile := ShopArt.arc_points(mouth + Vector2(0, -2), Vector2(6, 5.5), 0.0, PI, 10)
			ShopArt.shape(ci, smile, Color("8f2f28"), 1.8)
			ci.draw_line(mouth + Vector2(-3.5, -1), mouth + Vector2(3.5, -1), Color.WHITE, 2.2)
		Mood.NEUTRAL:
			ci.draw_line(mouth + Vector2(-5, 0), mouth + Vector2(5, 0), ShopTheme.INK, 2.6, true)


func _paint_hair_front(ci: ShopBrush) -> void:
	match look.style:
		&"pendek", &"konde", &"kuncir", &"panjang", &"ikat":
			_paint_fringe(ci, look.hair)
		&"keriting":
			_paint_fringe(ci, look.hair)
			for i in 7:
				var at := Vector2(0, -19) + Vector2.from_angle(PI + 0.12 + i * (PI - 0.24) / 6.0) * Vector2(23, 21)
				ci.draw_circle(at, 7.5, ShopArt.LINE, true, -1.0, true)
				ci.draw_circle(at, 6.0, look.hair, true, -1.0, true)
		&"botak":
			for x in [-1.0, 1.0]:
				ShopArt.oval(ci, Vector2(x * 22, -21), Vector2(5, 7), look.hair, 2.0)
			ci.draw_arc(Vector2(-6, -30), 8, PI * 1.15, PI * 1.5, 6, Color(1, 1, 1, 0.5), 3.0, true)
		&"peci":
			ShopArt.shape(ci, PackedVector2Array([Vector2(-23, -26), Vector2(-20, -44), Vector2(20, -44), Vector2(23, -26),
					Vector2(0, -29)]), Color("26212b"))
			ci.draw_line(Vector2(-19, -40), Vector2(19, -40), Color("5a5166"), 2.0)
		&"topi":
			var dome := ShopArt.arc_points(Vector2(0, -24), Vector2(23.5, 19), PI, TAU, 14)
			ShopArt.shape(ci, dome, look.accent)
			ShopArt.block(ci, Rect2(-15 + _face * 9, -29, 30, 7), look.accent.darkened(0.22), 3, 2)
	if look.style == &"ikat":
		# Ikat kepala pemilik warung.
		ShopArt.shape(ci, PackedVector2Array([Vector2(-23, -26), Vector2(0, -33), Vector2(23, -26), Vector2(22, -33),
				Vector2(0, -40), Vector2(-22, -33)]), look.accent, 2.0)
		ShopArt.shape(ci, PackedVector2Array([Vector2(21, -30), Vector2(33, -36), Vector2(31, -24)]), look.accent, 2.0)


func _paint_fringe(ci: ShopBrush, color: Color) -> void:
	var points := ShopArt.arc_points(Vector2(0, -18), Vector2(24.5, 23.5), PI - 0.1, TAU + 0.1, 16)
	points.append_array(PackedVector2Array([Vector2(19, -24), Vector2(10 - _face * 3, -31), Vector2(-3 - _face * 4, -26),
			Vector2(-13, -30), Vector2(-19, -23)]))
	ShopArt.shape(ci, points, color)
