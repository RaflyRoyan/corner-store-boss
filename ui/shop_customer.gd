class_name ShopCustomer
extends Node2D
## Satu pembeli di layar: masuk, singgah di rak, menunggu, dilayani, lalu pulang.
## Aturan permainan yang memutuskan; di sini hanya mengejar keadaan terbaru.

## Singgah di rak; barangnya melayang ke keranjang.
signal picked(customer: ShopCustomer)

enum Mode { VISITING, WAITING, LEAVING, GONE }

const PICK_SECONDS := 0.14

var id := 0
var mode := Mode.GONE
var till := -1
## Tempat menunggu yang dipakai; -1 jika tidak ada.
var slot := -1
var item := &""
## Penanda sync() terakhir yang masih melihat pembeli ini.
var seen_at := -1

var _art: ShopCrowd
var _mesh: ArrayMesh
var _target := Vector2.ZERO
var _stop := Vector2.ZERO
var _pause := 0.0
var _speed := 0.0
var _phase := 0.0
var _size := 1.0
var _side := 1.0
var _time := 0.0


func start(customer_id: int, art: ShopCrowd, size_scale: float) -> void:
	id = customer_id
	_art = art
	_size = size_scale * art.height
	_time = customer_id * 0.7
	_phase = customer_id
	_speed = 0.0
	_pause = 0.0
	till = -1
	slot = -1
	mode = Mode.WAITING
	show()


func go_to(target: Vector2) -> void:
	_target = target


func visit(stop: Vector2, goods: StringName) -> void:
	mode = Mode.VISITING
	_stop = stop
	item = goods


func leave(target: Vector2) -> void:
	mode = Mode.LEAVING
	_target = target


## Langsung di tempatnya tanpa berjalan.
func snap() -> void:
	mode = Mode.WAITING
	position = _target
	_speed = 0.0
	_show_standing()
	scale = Vector2.ONE * _size


func advance(delta: float, pace: float, cheering: bool) -> void:
	_time += delta
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0:
			mode = Mode.WAITING
		return
	var target := _stop if mode == Mode.VISITING else _target
	var gap := target - position
	var distance := gap.length()
	if distance < 1.0:
		match mode:
			Mode.VISITING:
				_pause = PICK_SECONDS
				picked.emit(self)
			Mode.LEAVING:
				mode = Mode.GONE
			_:
				_stand(cheering)
		return
	# Melaju cepat, lalu melambat halus di dekat tujuan.
	var wanted := pace if mode == Mode.LEAVING else minf(pace, distance * 8.0 + 90.0)
	_speed = move_toward(_speed, wanted, pace * 9.0 * delta)
	var step := minf(_speed * delta, distance)
	position += gap / distance * step
	# Langkah dibatasi supaya kaki tidak tampak bergetar saat sangat cepat.
	_phase += minf(step * 0.05 / _size, delta * 26.0)
	if absf(gap.x) > 3.0:
		_side = signf(gap.x)
	scale = Vector2(_side * _size, _size)
	var frames := _art.leaving if mode == Mode.LEAVING else _art.entering
	_show(frames[int(_phase / TAU * ShopCrowd.FRAMES) % ShopCrowd.FRAMES])


func _stand(cheering: bool) -> void:
	_speed = 0.0
	_show_standing()
	# Bernapas pelan, atau melonjak-lonjak saat Mode Ramai.
	var wave := absf(sin(_time * 6.0)) * 0.09 if cheering else sin(_time * 2.4) * 0.014
	scale = Vector2(_size * (1.0 - wave * 0.4), _size * (1.0 + wave))


func _show_standing() -> void:
	_show(_art.standing[id % 2 if till < 0 else 0])


func _show(mesh: ArrayMesh) -> void:
	if _mesh != mesh:
		_mesh = mesh
		queue_redraw()


func _draw() -> void:
	if _mesh != null:
		draw_mesh(_mesh, null)
