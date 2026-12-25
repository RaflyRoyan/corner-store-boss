class_name ShopCrowd
extends RefCounted
## Gambar jadi semua pembeli: setiap pose satu mesh, sehingga satu orang hanya satu
## perintah gambar. Penampilan baru dicetak sedikit demi sedikit,
## paling banyak satu mesh per frame; pembeli hanya memakai penampilan yang sudah selesai.

const FRAMES := 8
const POSES := FRAMES * 2 + 2
## Cukup untuk toko baru; sisanya menyusul satu mesh per frame.
const FIRST := 5

## Banyaknya mesh yang sudah dicetak.
static var baked := 0
static var _ready_looks: Array[ShopCrowd] = []
static var _model: ShopPerson
static var _current: ShopCrowd

## Berjalan masuk, berjalan pulang membawa kantong, lalu berdiri senang dan biasa.
var entering: Array[ArrayMesh] = []
var leaving: Array[ArrayMesh] = []
var standing: Array[ArrayMesh] = []
var height := 1.0


static func prepare() -> void:
	while _ready_looks.size() < FIRST:
		bake_one()


static func is_complete() -> bool:
	return _ready_looks.size() >= ShopLook.CAST


## Penampilan siap pakai untuk pembeli ke-`number`.
static func pick(number: int) -> ShopCrowd:
	return _ready_looks[posmod(number * 7, _ready_looks.size())]


static func bake_one() -> void:
	if is_complete():
		return
	var step := baked % POSES
	var look := ShopLook.customer(_ready_looks.size())
	if step == 0:
		_model = ShopPerson.new()
		_current = ShopCrowd.new()
		_current.height = look.height
	_model.dress_up(look, 1.0)
	var phase := TAU * (step % FRAMES) / FRAMES
	if step < FRAMES:
		_model.face(1)
		_model.pose(phase, 1.0)
		_current.entering.append(_model.flatten().to_mesh())
	elif step < FRAMES * 2:
		_model.face(1)
		_model.set_held(&"kresek")
		_model.pose(phase, 1.0)
		_current.leaving.append(_model.flatten().to_mesh())
	else:
		_model.set_mood(ShopPerson.Mood.HAPPY if step == FRAMES * 2 else ShopPerson.Mood.NEUTRAL)
		_model.set_held(&"keranjang")
		_model.pose(0.0, 0.0)
		_current.standing.append(_model.flatten().to_mesh())
	baked += 1
	if step == POSES - 1:
		_ready_looks.append(_current)
		look.art.clear()
		_model.free()
		_model = null
