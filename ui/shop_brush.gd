class_name ShopBrush
extends RefCounted
## Pengganti fungsi draw_* yang mengumpulkan semua bentuk menjadi satu daftar segitiga.
## Tanpa ini setiap bentuk menjadi satu perintah gambar, terlalu berat untuk HP.
## Tulisan selalu berada di atas semua bentuk dari kuas yang sama.

## Lebar tepi yang memudar supaya garis tampak halus.
const SOFT := 0.8

var points := PackedVector2Array()
var colors := PackedColorArray()

var _transform := Transform2D.IDENTITY
var _texts: Array[Array] = []


## Meneruskan hasil kuas ke `item`; dipanggil dari _draw.
func paint(item: CanvasItem) -> void:
	if not points.is_empty():
		RenderingServer.canvas_item_add_triangle_array(item.get_canvas_item(), PackedInt32Array(), points, colors)
	for entry in _texts:
		item.draw_set_transform_matrix(entry[0])
		item.draw_string(entry[1], entry[2], entry[3], HORIZONTAL_ALIGNMENT_LEFT, -1, entry[4], entry[5])
	if not _texts.is_empty():
		item.draw_set_transform_matrix(Transform2D.IDENTITY)


## Menyalin gambar yang sudah jadi pada transformasi sekarang, atau pada `where`.
func stamp(other: ShopBrush, where := _transform) -> void:
	points.append_array(where * other.points)
	colors.append_array(other.colors)


## Gambar tanpa tulisan sebagai satu mesh.
func to_mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh


func draw_set_transform(at: Vector2, angle := 0.0, size_scale := Vector2.ONE) -> void:
	_transform = Transform2D(angle, size_scale, 0.0, at)


func draw_string(font: Font, at: Vector2, words: String, size: int, color: Color) -> void:
	_texts.append([_transform, font, at, words, size, color])


func draw_colored_polygon(outline: PackedVector2Array, color: Color) -> void:
	var order := Geometry2D.triangulate_polygon(outline)
	var from := points.size()
	points.resize(from + order.size())
	colors.resize(from + order.size())
	for i in order.size():
		points[from + i] = _transform * outline[order[i]]
		colors[from + i] = color


## Bidang cembung dengan warna berbeda di setiap sudut.
func draw_polygon(outline: PackedVector2Array, shades: PackedColorArray) -> void:
	for i in range(1, outline.size() - 1):
		for corner in [0, i, i + 1]:
			points.append(_transform * outline[corner])
			colors.append(shades[corner])


func draw_rect(rect: Rect2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)]), color)


func draw_line(from: Vector2, to: Vector2, color: Color, width := 1.0, _smooth := true) -> void:
	_stroke(PackedVector2Array([from, to]), color, width, false)


func draw_polyline(line: PackedVector2Array, color: Color, width := 1.0, _smooth := true) -> void:
	_stroke(line, color, width, false)


func draw_loop(line: PackedVector2Array, color: Color, width: float) -> void:
	_stroke(line, color, width, true)


func draw_arc(center: Vector2, radius: float, from: float, to: float, count: int, color: Color,
		width := 1.0, _smooth := true) -> void:
	_stroke(ShopArt.arc_points(center, Vector2(radius, radius), from, to, count), color, width, false)


func draw_circle(center: Vector2, radius: float, color: Color, _filled := true, _width := -1.0, _smooth := true) -> void:
	ShopArt.oval(self, center, Vector2(radius, radius), color, 0.0)


## Pita dengan bagian tengah penuh dan kedua tepi memudar; sudutnya disambung miring.
func _stroke(line: PackedVector2Array, color: Color, width: float, closed: bool) -> void:
	var count := line.size()
	var clear := Color(color, 0.0)
	var half := maxf(0.0, width / 2.0 - SOFT / 2.0)
	var edges: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	for edge in edges:
		edge.resize(count)
	for i in count:
		var here := line[i]
		var before := (here - line[i - 1]).normalized() if i > 0 or closed else Vector2.ZERO
		var after := (line[(i + 1) % count] - here).normalized() if i < count - 1 or closed else Vector2.ZERO
		var along := (before + after).normalized()
		var side := along.orthogonal()
		var straight := before if before != Vector2.ZERO else after
		side /= maxf(0.6, absf(along.dot(straight)))
		edges[0][i] = here - side * (half + SOFT)
		edges[1][i] = here - side * half
		edges[2][i] = here + side * half
		edges[3][i] = here + side * (half + SOFT)
	for i in 4:
		edges[i] = _transform * edges[i]
	var segments := count if closed else count - 1
	var bands := 3 if half > 0.0 else 2
	var at := points.size()
	points.resize(at + segments * bands * 6)
	colors.resize(at + segments * bands * 6)
	for band in bands:
		var a := edges[band if bands == 3 else band * 2]
		var b := edges[band + 1 if bands == 3 else band * 2 + 1]
		var first := clear if band == 0 else color
		var second := clear if band == bands - 1 else color
		for i in segments:
			var next := (i + 1) % count
			points[at] = a[i]
			points[at + 1] = a[next]
			points[at + 2] = b[i]
			points[at + 3] = a[next]
			points[at + 4] = b[next]
			points[at + 5] = b[i]
			colors[at] = first
			colors[at + 1] = first
			colors[at + 2] = second
			colors[at + 3] = first
			colors[at + 4] = second
			colors[at + 5] = second
			at += 6
