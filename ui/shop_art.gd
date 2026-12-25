class_name ShopArt
extends RefCounted
## Kuas bersama adegan toko: garis tepi cokelat, sudut membulat, dan gambar barang.
## Semua fungsi menggambar ke `ci` di dalam _draw miliknya.

const LINE := Color("4b3224")
const WIDTH := 2.5
const SOFT_EDGE := 0.8
const WOOD_DARK := Color("8a5630")
const SHADOW := Color(0.23, 0.13, 0.07, 0.22)

static var _goods := {}
static var _bold: FontVariation


## Bagian gambar yang tersimpan: isinya digambar ulang hanya saat queue_redraw(),
## sedangkan gerakannya cukup lewat posisi, putaran, dan skala.
class Part extends Node2D:
	var painter: Callable
	## Gambar jadi yang dipakai bersama; `key` memilih isinya. Null berarti selalu dibuat baru.
	var cache: Variant
	var key: Variant

	func _init(paint := Callable(), at := Vector2.ZERO) -> void:
		painter = paint
		position = at

	func brush() -> ShopBrush:
		var done: ShopBrush = cache.get(key) if cache != null else null
		if done == null:
			done = ShopBrush.new()
			painter.call(done)
			if cache != null:
				cache[key] = done
		return done

	func _draw() -> void:
		if painter.is_valid():
			brush().paint(self)


static func font() -> Font:
	if _bold == null:
		_bold = ShopTheme.font(700)
	return _bold


static func text_width(text: String, size: int) -> float:
	return font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Teks dengan titik tengah di `center`.
static func text(ci: ShopBrush, words: String, center: Vector2, size: int, color: Color) -> void:
	var at := center + Vector2(-text_width(words, size) / 2.0,
			(font().get_ascent(size) - font().get_descent(size)) / 2.0)
	ci.draw_string(font(), at, words, size, color)


static func block(ci: ShopBrush, rect: Rect2, fill: Color, radius := 4, width := WIDTH, line := LINE) -> void:
	var inner := rect.grow(-width / 2.0)
	var round_by := clampf(radius - width / 2.0, 0.0, minf(inner.size.x, inner.size.y) / 2.0)
	if round_by < 0.5:
		shape(ci, PackedVector2Array([inner.position, Vector2(inner.end.x, inner.position.y), inner.end,
				Vector2(inner.position.x, inner.end.y)]), fill, width, line)
		return
	var steps := 3 if round_by < 5.0 else 5
	var points := PackedVector2Array()
	for corner in 4:
		var center := Vector2(inner.end.x - round_by if corner in [0, 3] else inner.position.x + round_by,
				inner.end.y - round_by if corner < 2 else inner.position.y + round_by)
		points.append_array(arc_points(center, Vector2(round_by, round_by), PI / 2.0 * corner, PI / 2.0 * (corner + 1), steps))
	shape(ci, _distinct(points), fill, width, line)


## Titik kembar membuat arah garis tidak jelas.
static func _distinct(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in points:
		if result.is_empty() or not (point.is_equal_approx(result[-1]) or point.is_equal_approx(result[0])):
			result.append(point)
	return result


## Bidang tanpa garis tepi.
static func flat(ci: ShopBrush, rect: Rect2, fill: Color, radius := 0) -> void:
	if radius == 0:
		ci.draw_rect(rect, fill)
	else:
		block(ci, rect, fill, radius, 0)


static func shape(ci: ShopBrush, points: PackedVector2Array, fill: Color, width := WIDTH, line := LINE) -> void:
	ci.draw_colored_polygon(points, fill)
	# Tanpa garis tepi, pinggirnya tetap dihaluskan dengan warna isinya.
	ci.draw_loop(points, line if width > 0.0 else fill, maxf(width, SOFT_EDGE))


static func oval(ci: ShopBrush, center: Vector2, radii: Vector2, fill: Color, width := WIDTH, line := LINE) -> void:
	var count := clampi(roundi(maxf(radii.x, radii.y) * 0.7) + 7, 8, 28)
	shape(ci, arc_points(center, radii, 0.0, TAU * (count - 1.0) / count, count), fill, width, line)


static func arc_points(center: Vector2, radii: Vector2, from: float, to: float, count: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in count:
		points.append(center + Vector2.from_angle(lerpf(from, to, float(i) / (count - 1))) * radii)
	return points


## Garis lengkung tertutup yang halus melewati semua titik.
static func smooth(points: PackedVector2Array, steps := 5) -> PackedVector2Array:
	var result := PackedVector2Array()
	var count := points.size()
	for i in count:
		var a := points[i]
		var b := points[(i + 1) % count]
		for step in steps:
			result.append(a.cubic_interpolate(b, points[i - 1], points[(i + 2) % count], float(step) / steps))
	return result


## Lengan dan kaki: garis tebal berujung bulat dengan tepi cokelat.
static func limb(ci: ShopBrush, from: Vector2, to: Vector2, width: float, fill: Color) -> void:
	for layer in [[width + WIDTH * 2.0, LINE], [width, fill]]:
		ci.draw_line(from, to, layer[1], layer[0], true)
		ci.draw_circle(from, layer[0] / 2.0, layer[1], true, -1.0, true)
		ci.draw_circle(to, layer[0] / 2.0, layer[1], true, -1.0, true)


static func star(center: Vector2, outer: float, inner: float, tips: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in tips * 2:
		points.append(center + Vector2.from_angle(PI * i / tips - PI / 2.0) * (outer if i % 2 == 0 else inner))
	return points


static func coin(ci: ShopBrush, radius: float) -> void:
	oval(ci, Vector2.ZERO, Vector2(radius, radius), Color("ffc93c"), 2.0, Color("8f5a10"))
	ci.draw_arc(Vector2.ZERO, radius * 0.62, 0, TAU, 16, Color("d8941a"), 2.0, true)
	ci.draw_line(Vector2(0, -radius * 0.3), Vector2(0, radius * 0.3), Color("8f5a10"), 2.5)


## Barang berdiri di atas (0, 0), paling tinggi 42 dan paling lebar 32.
static func goods(ci: ShopBrush, id: StringName) -> void:
	if not _goods.has(id):
		var brush := ShopBrush.new()
		_paint_goods(brush, id)
		_goods[id] = brush
	ci.stamp(_goods[id])


static func _paint_goods(ci: ShopBrush, id: StringName) -> void:
	match id:
		&"beras":
			shape(ci, smooth(PackedVector2Array([Vector2(-14, -2), Vector2(-15, -24), Vector2(-7, -32),
					Vector2(7, -32), Vector2(15, -24), Vector2(14, -2), Vector2(0, 0)]), 4), Color("f7efd9"), 2.0)
			shape(ci, PackedVector2Array([Vector2(-7, -32), Vector2(-10, -40), Vector2(10, -40), Vector2(7, -32)]),
					Color("e3d3ab"), 2.0)
			ci.draw_line(Vector2(-7, -32), Vector2(7, -32), Color("c0392b"), 3.5)
			flat(ci, Rect2(-13, -22, 26, 13), Color("2f8a5f"))
			for x in [-6, 0, 6]:
				oval(ci, Vector2(x, -15.5), Vector2(1.8, 4.0), Color.WHITE, 0.0)
		&"mi":
			block(ci, Rect2(-15, -36, 30, 36), Color("ef7d2b"), 3, 2)
			for y in [-34.0, -4.0]:
				ci.draw_line(Vector2(-13, y), Vector2(13, y), Color("ffd35c"), 3.0)
			oval(ci, Vector2(0, -15), Vector2(11, 7), Color("fff6de"), 1.5)
			for x in [-5, 0, 5]:
				ci.draw_arc(Vector2(x, -18), 3.0, PI, TAU, 8, Color("e0a51e"), 2.5, true)
			flat(ci, Rect2(-9, -30, 18, 5), Color("c0392b"), 2)
		&"telur":
			for egg in [Vector2(-7.5, -12), Vector2(7.5, -12), Vector2(0, -25)]:
				oval(ci, egg, Vector2(7.6, 9.6), Color("e2a878"), 2.0)
				ci.draw_circle(egg + Vector2(-2.5, -3.5), 2.2, Color("fbdcc0"), true, -1.0, true)
			block(ci, Rect2(-16, -9, 32, 9), Color("9aa6a8"), 3, 2)
		&"susu":
			shape(ci, PackedVector2Array([Vector2(-12, -30), Vector2(-7, -40), Vector2(7, -40), Vector2(12, -30)]),
					Color("bfe0f2"), 2.0)
			block(ci, Rect2(-13, -31, 26, 31), Color.WHITE, 2, 2)
			flat(ci, Rect2(-11, -15, 22, 13), Color("3a86c8"))
			ci.draw_circle(Vector2(0, -20), 5.5, Color("3a86c8"), true, -1.0, true)
			ci.draw_circle(Vector2(0, -20), 2.5, Color.WHITE, true, -1.0, true)
		&"roti":
			shape(ci, smooth(PackedVector2Array([Vector2(-12, -1), Vector2(-12, -18), Vector2(-16, -26),
					Vector2(-9, -35), Vector2(9, -35), Vector2(16, -26), Vector2(12, -18), Vector2(12, -1)]), 4),
					Color("c67a33"), 2.0)
			shape(ci, smooth(PackedVector2Array([Vector2(-8, -4), Vector2(-8, -18), Vector2(-11, -25),
					Vector2(-6, -30), Vector2(6, -30), Vector2(11, -25), Vector2(8, -18), Vector2(8, -4)]), 4),
					Color("f8d79a"), 0.0)
			ci.draw_line(Vector2(-3, -24), Vector2(-3, -20), Color("c67a33"), 2.0)
			ci.draw_line(Vector2(4, -17), Vector2(4, -13), Color("c67a33"), 2.0)
		&"minyak":
			block(ci, Rect2(-5, -41, 10, 9), Color("c0392b"), 2, 2)
			shape(ci, smooth(PackedVector2Array([Vector2(-12, -1), Vector2(-13, -20), Vector2(-5, -33),
					Vector2(5, -33), Vector2(13, -20), Vector2(12, -1)]), 4), Color("f5b92e"), 2.0)
			flat(ci, Rect2(-10, -18, 20, 11), Color("fff6de"), 2)
			shape(ci, smooth(PackedVector2Array([Vector2(0, -17), Vector2(3.5, -11), Vector2(0, -8.5), Vector2(-3.5, -11)]), 3),
					Color("e08e12"), 0.0)
		&"sabun":
			block(ci, Rect2(-15, -25, 30, 25), Color("e8709a"), 5, 2)
			block(ci, Rect2(-10, -18, 20, 12), Color("fbd3e0"), 6, 0)
			for bubble in [Vector3(-8, -31, 4), Vector3(1, -34, 5.5), Vector3(10, -30, 3.5)]:
				oval(ci, Vector2(bubble.x, bubble.y), Vector2(bubble.z, bubble.z), Color("dff3ff"), 1.5, Color("4e8fb5"))
		&"air":
			block(ci, Rect2(-5, -42, 10, 8), Color("2466a8"), 2, 2)
			shape(ci, smooth(PackedVector2Array([Vector2(-10, -1), Vector2(-11, -26), Vector2(-5, -35),
					Vector2(5, -35), Vector2(11, -26), Vector2(10, -1)]), 4), Color("a9dcf5"), 2.0)
			flat(ci, Rect2(-10, -22, 20, 11), Color("2466a8"))
			ci.draw_line(Vector2(-6, -16.5), Vector2(6, -16.5), Color.WHITE, 2.5)


## Hitungan balasan ketukan: naik cepat lalu mengayun berhenti, 1 ke 0.
static func spring(left: float, total: float) -> float:
	var t := 1.0 - left / total
	return sin(t * PI * 3.0) * (1.0 - t) * (1.0 - t)
