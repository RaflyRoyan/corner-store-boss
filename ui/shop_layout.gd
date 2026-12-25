class_name ShopLayout
extends RefCounted
## Tata letak adegan toko: hanya hitungan, tanpa node.
## Dari atas: papan nama, dua baris rak, lantai untuk pembeli, lalu meja kasir.

const MARGIN := 10.0
const GAP := 8.0
const COLUMNS := 4
const TILLS := 3
## Orang yang digambar menunggu paling banyak; sisanya ditulis sebagai jumlah.
const CROWD := 48
## Jarak antarorang dan antarbaris pada skala 1.
const PITCH := 64.0
const ROW_GAP := 50.0
## Lantai yang tinggi memberi jarak lebih supaya orang tidak menumpuk di bawah.
const ROW_GAP_TALL := 68.0

var size := Vector2(720, 640)
## Ukuran orang.
var people := 0.8
var till_scale := 0.85
var strip_bottom := 0.0
var floor_top := 0.0
var aisle := 0.0
var cells: Array[Rect2] = []
## Per kasir: sudut kiri bawah meja, tempat penjaganya, dan tempat pembeli.
var till_spots: Array[Vector2] = []
var worker_spots: Array[Vector2] = []
var serve_spots: Array[Vector2] = []
## Tempat menunggu, dari yang paling dekat dengan kasir.
var waiting: Array[Vector2] = []


func arrange(area: Vector2, tills: int) -> void:
	size = Vector2(maxf(area.x, 480.0), maxf(area.y, 480.0))
	var tall := clampf((size.y - 540.0) / 300.0, 0.0, 1.6)
	people = lerpf(0.72, 0.95, tall)
	till_scale = lerpf(0.82, 1.0, tall)
	strip_bottom = lerpf(50.0, 72.0, tall)
	var shelf_tall := lerpf(112.0, 160.0, tall)
	floor_top = strip_bottom + shelf_tall * 2.0
	cells.clear()
	var width := (size.x - MARGIN * 2 - GAP * (COLUMNS - 1)) / COLUMNS
	for i in COLUMNS * 2:
		@warning_ignore("integer_division")
		cells.append(Rect2(MARGIN + (i % COLUMNS) * (width + GAP), strip_bottom + (i / COLUMNS) * shelf_tall,
				width, shelf_tall - 6.0))
	aisle = floor_top + 26.0 * people
	_arrange_tills(tills)
	_arrange_crowd(tills)


func door(right: bool) -> Vector2:
	return Vector2(size.x + 14.0 if right else -14.0, aisle + 16.0)


## Kasir berbagi lebar toko; satu kasir berada di tengah.
func _arrange_tills(tills: int) -> void:
	till_spots.clear()
	worker_spots.clear()
	serve_spots.clear()
	var wide := (ShopTill.WIDE + 12.0) * till_scale + 44.0 * people
	for i in TILLS:
		var x := size.x * (i + 0.5) / tills - wide / 2.0
		till_spots.append(Vector2(x, size.y - 6.0))
		worker_spots.append(Vector2(x + 44.0 * till_scale, size.y - 22.0 * till_scale))
		serve_spots.append(Vector2(x + (ShopTill.WIDE + 12.0) * till_scale + 22.0 * people, size.y - 12.0))


func _arrange_crowd(tills: int) -> void:
	waiting.clear()
	var front := size.y - 12.0 - 60.0 * people
	var gap := lerpf(ROW_GAP, ROW_GAP_TALL, clampf((size.y - 640.0) / 350.0, 0.0, 1.0)) * people
	var rows := maxi(1, floori((front - aisle) / gap) + 1)
	var columns := floori((size.x - 120.0) / (PITCH * people)) + 1
	var pitch := (size.x - 120.0) / (columns - 1)
	var center := size.x / 2.0
	var ranked: Array[Vector3] = []
	for row in rows:
		for column in columns:
			var x := 60.0 + column * pitch + (pitch * 0.4 if row % 2 == 1 and column < columns - 1 else 0.0)
			# Sedikit tidak rata supaya tampak seperti kerumunan, bukan barisan.
			var spot := Vector2(x + (column * 37 % 11 - 5), front - row * gap + (column * 53 % 9 - 4))
			ranked.append(Vector3(spot.x, spot.y, row * gap + absf(x - center) * 0.42))
	ranked.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z < b.z)
	for spot in ranked.slice(0, CROWD):
		waiting.append(Vector2(spot.x, spot.y))
