class_name ShopEffects
extends Node2D
## Balasan singkat di atas adegan: riak ketukan, uang masuk, koin, dan catatan pembelian.
## Node dipakai ulang; gambar tanpa tulisan hanya dibuat sekali per jenis.

const LIMIT := 72
const LIFE := {&"tap": 0.45, &"count": 0.6, &"sale": 1.1, &"rush": 1.1, &"note": 1.3, &"coin": 0.8, &"item": 0.4}

## Kecepatan naik tulisan; lebih dari tinggi satu label dalam jeda ShopScene.SALE_SECONDS.
const RISE := 105.0


class Pop extends ShopArt.Part:
	static var shared := {}

	var kind := &""
	var text := ""
	var age := 0.0
	var life := 1.0
	var from := Vector2.ZERO
	var velocity := Vector2.ZERO
	var active := false

	func _init() -> void:
		super(_paint)

	func _paint(ci: ShopBrush) -> void:
		match kind:
			&"tap":
				ShopArt.oval(ci, Vector2.ZERO, Vector2(46, 46), Color(1, 0.95, 0.7, 0.35), 0.0)
				ci.draw_arc(Vector2.ZERO, 44.0, 0, TAU, 32, ShopArt.LINE, 9.0)
				ci.draw_arc(Vector2.ZERO, 44.0, 0, TAU, 32, ShopTheme.CARD, 5.0)
				for i in 8:
					var way := Vector2.from_angle(TAU * (i + 0.5) / 8.0)
					ShopArt.limb(ci, way * 60.0, way * 78.0, 6.0, ShopTheme.YELLOW if i % 2 == 0 else ShopTheme.CARD)
			&"count":
				# Kepala kecil di samping jumlah pembeli yang datang.
				var wide := ShopArt.text_width(text, 32) + 50.0
				ShopArt.block(ci, Rect2(-wide / 2.0, -21, wide, 42), ShopTheme.CARD, 21, 3)
				ShopArt.oval(ci, Vector2(-wide / 2.0 + 23, 8), Vector2(11, 7), Color("2f8fc0"), 2.0)
				ShopArt.oval(ci, Vector2(-wide / 2.0 + 23, -5), Vector2(8, 8), ShopLook.SKINS[1], 2.0)
				ShopArt.text(ci, text, Vector2(17, 0), 32, ShopTheme.GREEN)
			&"sale":
				var wide := ShopArt.text_width(text, 30) + 24.0
				ShopArt.block(ci, Rect2(-wide / 2.0, -20, wide, 40), ShopTheme.GREEN, 20, 3, ShopTheme.CREAM)
				ShopArt.text(ci, text, Vector2.ZERO, 30, ShopTheme.CREAM)
			&"rush":
				var wide := ShopArt.text_width(text, 34) + 34.0
				var burst := ShopArt.star(Vector2.ZERO, 1.0, 0.8, 16)
				for i in burst.size():
					burst[i] *= Vector2(wide * 0.6, 42.0)
				ShopArt.shape(ci, burst, Color("ff9f2e"), 3.0)
				ShopArt.block(ci, Rect2(-wide / 2.0, -22, wide, 44), ShopTheme.YELLOW, 14, 3)
				ShopArt.text(ci, text, Vector2.ZERO, 34, ShopTheme.INK)
			&"note":
				var wide := ShopArt.text_width(text, 26) + 26.0
				ShopArt.block(ci, Rect2(-wide / 2.0, -20, wide, 40), ShopTheme.YELLOW, 12, 3)
				ShopArt.text(ci, text, Vector2.ZERO, 26, ShopTheme.INK)
			&"coin":
				ShopArt.coin(ci, 10.0)
			_:
				ci.draw_set_transform(Vector2(0, 18))
				ShopArt.goods(ci, kind)

	func start(new_kind: StringName, at: Vector2, words := "") -> void:
		if kind != new_kind or text != words or words != "":
			kind = new_kind
			text = words
			cache = shared if words == "" else null
			key = kind
			queue_redraw()
		life = LIFE.get(kind, LIFE[&"item"])
		age = 0.0
		from = at
		position = at
		velocity = Vector2.ZERO
		active = true
		scale = Vector2.ONE * 0.3
		modulate.a = 1.0
		show()

	func advance(delta: float) -> void:
		age += delta
		if age >= life:
			active = false
			hide()
			return
		var t := age / life
		match kind:
			&"tap":
				scale = Vector2.ONE * lerpf(0.45, 1.15, ease(t, 0.35))
				modulate.a = 1.0 - t * t
			&"coin":
				position = from + velocity * age + Vector2(0, 640.0 * age * age)
				# Koin berputar.
				scale = Vector2(absf(cos(age * 9.0)) * 0.8 + 0.2, 1.0)
				modulate.a = 1.0 - smoothstep(0.75, 1.0, t)
			&"count", &"sale", &"rush", &"note":
				var grow := minf(1.0, age / 0.18)
				scale = Vector2.ONE * (smoothstep(0.0, 0.7, grow) + sin(grow * PI) * 0.22)
				position = from + Vector2(0, -age * RISE)
				modulate.a = 1.0 - smoothstep(0.7, 1.0, t)
			_:
				position = from.lerp(from + velocity, ease(t, 0.5)) + Vector2(0, -sin(t * PI) * 24.0)
				scale = Vector2.ONE * lerpf(0.9, 0.5, t)


## Ukuran adegan; tulisan dijaga supaya tidak keluar tepinya.
var bounds := Vector2(720, 640)

var _pops: Array[Pop] = []
var _next := 0


func clear() -> void:
	for pop in _pops:
		pop.active = false
		pop.hide()


func animate(delta: float) -> void:
	for pop in _pops:
		if pop.active:
			pop.advance(delta)


func tap(at: Vector2, arrived: int) -> void:
	_take().start(&"tap", at)
	if arrived > 0:
		_take().start(&"count", _inside(at + Vector2(0, -58), 60.0), "+%d" % arrived)


func sale(at: Vector2, amount: int, rush: bool) -> void:
	for i in 4 if rush else 2:
		var coin := _take()
		coin.start(&"coin", at + Vector2(0, 10))
		coin.velocity = Vector2((i - (1.5 if rush else 0.5)) * 90.0, -300.0 - (i * 37) % 90)
	_take().start(&"rush" if rush else &"sale", _inside(at, 100.0), "+" + Format.rupiah(amount))


func note(at: Vector2, words: String) -> void:
	_take().start(&"note", _inside(at, ShopArt.text_width(words, 26) / 2.0 + 16.0), words)


## Barang melayang dari rak ke keranjang.
func pick(item: StringName, from: Vector2, to: Vector2) -> void:
	var pop := _take()
	pop.start(item, from)
	pop.velocity = to - from


func count(kind: StringName) -> int:
	var total := 0
	for pop in _pops:
		if pop.active and pop.kind == kind:
			total += 1
	return total


## Jarak efek terdekat sejenis dari `at`.
func nearest(kind: StringName, at: Vector2) -> float:
	var best := INF
	for pop in _pops:
		if pop.active and pop.kind == kind:
			best = minf(best, pop.position.distance_to(at))
	return best


func _inside(at: Vector2, half: float) -> Vector2:
	return Vector2(clampf(at.x, half, maxf(half, bounds.x - half)), clampf(at.y, 66.0, bounds.y - 24.0))


## Node bebas berikutnya; jika semua terpakai, yang paling lama digantikan.
func _take() -> Pop:
	for i in _pops.size():
		var pop := _pops[(_next + i) % _pops.size()]
		if not pop.active:
			_next = (_next + i + 1) % _pops.size()
			return pop
	if _pops.size() < LIMIT:
		var pop := Pop.new()
		_pops.append(pop)
		add_child(pop)
		return pop
	var oldest := _pops[_next]
	_next = (_next + 1) % _pops.size()
	return oldest
