class_name ShopScene
extends Control
## Adegan toko yang bisa diketuk di mana saja. Aturan permainan yang memutuskan
## segalanya; adegan ini memutar kejadiannya dan mencocokkan jumlah orang.

## Satu jari menekan adegan, dalam koordinat adegan.
signal tapped(at: Vector2)

const MAX_FRAME := 0.1
## Sentuhan dan mouse di tempat yang sama dalam jeda ini adalah satu ketukan.
const SAME_TAP_MSEC := 60
## Jeda angka uang per kasir; penjualan di antaranya digabung.
const SALE_SECONDS := 0.4
## Lebih jarang jika kasirnya banyak, supaya orang tetap terlihat.
const SALE_SECONDS_BUSY := 0.65
## Orang yang sedang pulang paling banyak; selebihnya langsung hilang.
const LEAVING := 14
## Sampai jumlah ini pembeli sempat singgah di rak.
const CALM := 14
const WALK := 430.0
const RUN := 1050.0
const PROMOTER_LEVELS := [1, 12]

var layout := ShopLayout.new()
var backdrop := ShopBackdrop.new()
var effects := ShopEffects.new()
var banner := ShopBanner.new()
var shelves := {}
var rush := false
## Orang di dalam toko yang tidak digambar.
var unseen := 0
## Jumlah semua angka uang yang sudah dimunculkan sejak setup().
var money_shown := 0

var _shop: Shop
var _style: ShopStyle
var _tills: Array[ShopTill] = []
var _cashiers: Array[ShopPerson] = []
var _promoters: Array[ShopPerson] = []
## Pembeli di dalam toko yang digambar: nomor ke ShopCustomer.
var _inside := {}
var _leaving: Array[ShopCustomer] = []
var _spare: Array[ShopCustomer] = []
var _slots := PackedByteArray()
var _round := 0
var _frame := 0
var _pending := PackedInt64Array([0, 0, 0])
var _pending_rush: Array[bool] = [false, false, false]
var _sale_wait := PackedFloat32Array([0, 0, 0])
var _pace := WALK
var _tap_heat := 0.0
var _door_right := false
var _wave_left := 1.0
var _basket_level := -1
var _promo_level := -1
var _count_text := Vector2i(-1, -1)

var _last_press := Vector2(-1000, -1000)
var _last_press_msec := -1000
var _last_press_touch := false

var _shelf_layer := Node2D.new()
## Orang dan meja diurutkan dari belakang ke depan.
var _people := Node2D.new()
var _confetti := CPUParticles2D.new()
var _baskets := ShopArt.Part.new(_paint_baskets)
var _poster := ShopArt.Part.new(_paint_poster)
var _counter := ShopArt.Part.new(_paint_counter)
var _more := ShopArt.Part.new(_paint_more)


func _init() -> void:
	clip_contents = true
	mouse_filter = MOUSE_FILTER_STOP
	size_flags_horizontal = SIZE_EXPAND_FILL
	_people.y_sort_enabled = true
	for layer: Node2D in [backdrop, _confetti, _shelf_layer, _people, _counter, _more, effects, banner]:
		add_child(layer)
	for part: Node2D in [_baskets, _poster]:
		_people.add_child(part)
	for id: StringName in Balance.GOODS:
		var shelf := ShopShelf.new(id, Balance.GOODS[id].name)
		shelves[id] = shelf
		_shelf_layer.add_child(shelf)
	for i in ShopLayout.TILLS:
		_tills.append(ShopTill.new())
		_cashiers.append(ShopPerson.new())
		_people.add_child(_tills[i])
		_people.add_child(_cashiers[i])
	for i in PROMOTER_LEVELS.size():
		_promoters.append(ShopPerson.new())
		_people.add_child(_promoters[i])
	_prepare_confetti()
	ShopCrowd.prepare()


## Menampilkan `shop` seperti keadaannya sekarang, tanpa memutar kejadian lama.
func setup(shop: Shop) -> void:
	_shop = shop
	shop.take_events()
	money_shown = 0
	_pending.fill(0)
	effects.clear()
	banner.clear()
	_arrange()
	_set_rush(shop.rush_left > 0.0, true)


## Dipanggil setelah permainan berubah: langkah, ketukan, atau pembelian.
func sync() -> void:
	for event in _shop.take_events():
		_show_event(event)
	_match_customers(false)
	_refresh()
	if rush != (_shop.rush_left > 0.0):
		_set_rush(not rush, false)


## Balasan satu ketukan; `arrived` jumlah pembeli yang datang karenanya.
func show_tap(at: Vector2, arrived: int) -> void:
	effects.tap(at, arrived)
	_door_right = at.x > size.x / 2.0
	_tap_heat = minf(1.0, _tap_heat + 0.12)


## Pesan toko penuh dengan saran peningkatan.
func show_full(words: String) -> void:
	if not banner.is_celebrating():
		banner.show_full(words)


func end_full() -> void:
	banner.end_full()


func full_text() -> String:
	return banner.full_text if banner.is_full_shown() else ""


## Pembelian langsung terlihat di tempat yang berubah.
func show_purchase(id: StringName, note := "") -> void:
	sync()
	var at := Vector2(layout.size.x / 2.0, layout.aisle + 30.0)
	if shelves.has(id):
		shelves[id].pop()
		at = shelves[id].center()
	else:
		match id:
			&"kasir", &"meja":
				var newest := _shop.tills() - 1
				for i in shown_tills():
					_tills[i].ring_up()
				at = layout.serve_spots[newest if id == &"meja" else 0] + Vector2(-60, -130)
			&"karyawan":
				at = _promoters[0].position + Vector2(0, -120)
			&"promosi":
				at = _poster.position + Vector2(0, -130)
			&"keranjang":
				at = _baskets.position + Vector2(0, -110)
			&"pesta":
				at = backdrop.party_point() + Vector2(0, 50)
			&"penjaga":
				at = backdrop.guard_point() + Vector2(0, 50)
	if note != "":
		effects.note(at, note)


func people_count() -> int:
	return _inside.size() + _leaving.size()


## Pembeli di dalam toko yang digambar, tidak termasuk yang sedang pulang.
func shown_count() -> int:
	return _inside.size()


func shown_tills() -> int:
	return mini(_shop.tills(), ShopLayout.TILLS)


func has_promoter() -> bool:
	return _promoters[0].visible


func style_class() -> int:
	return _style.index


func is_celebrating() -> bool:
	return banner.is_celebrating()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _shop != null:
		_arrange()


func _process(delta: float) -> void:
	if _shop == null:
		return
	delta = minf(delta, MAX_FRAME)
	_tap_heat = maxf(0.0, _tap_heat - delta * 0.8)
	var crowd := clampf(_shop.customers.size() / 40.0, 0.0, 1.0)
	_pace = lerpf(WALK, RUN, maxf(crowd, _tap_heat)) * layout.people
	for id: int in _inside:
		_inside[id].advance(delta, _pace, rush)
	for i in range(_leaving.size() - 1, -1, -1):
		var customer := _leaving[i]
		customer.advance(delta, _pace, false)
		if customer.mode == ShopCustomer.Mode.GONE:
			_leaving.remove_at(i)
			_store(customer)
	for id: StringName in shelves:
		shelves[id].animate(delta)
	for i in shown_tills():
		_tills[i].animate(delta)
		_cashiers[i].animate(delta)
		_pop_sale(i, delta)
	_wave_left -= delta
	for promoter in _promoters:
		if promoter.visible:
			promoter.animate(delta)
	backdrop.animate(delta)
	effects.animate(delta)
	banner.animate(delta)
	# Penampilan baru dicetak paling banyak satu mesh per frame, lebih jarang saat diketuk cepat.
	_frame += 1
	if not ShopCrowd.is_complete() and (_tap_heat < 0.2 or _frame % 3 == 0):
		ShopCrowd.bake_one()


# --- Sentuhan ---

## Bereaksi saat ditekan. Setiap jari datang sebagai kejadian sentuh sendiri; mouse
## tiruan dari sentuhan yang sama diabaikan.
func _gui_input(event: InputEvent) -> void:
	var touch := event is InputEventScreenTouch
	if not touch and not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	if not event.pressed or (not touch and event.device == InputEvent.DEVICE_ID_EMULATION):
		return
	var now := Time.get_ticks_msec()
	if touch != _last_press_touch and now - _last_press_msec < SAME_TAP_MSEC \
			and _last_press.distance_to(event.position) < 4.0:
		return
	_last_press = event.position
	_last_press_msec = now
	_last_press_touch = touch
	tapped.emit(event.position)


# --- Membaca permainan ---

func _show_event(event: Dictionary) -> void:
	match event.type:
		&"arrive":
			_show_arrival(event)
		&"sale":
			var till := clampi(event.till, 0, ShopLayout.TILLS - 1)
			_pending[till] += event.amount
			_pending_rush[till] = event.rush
			var customer: ShopCustomer = _inside.get(event.customer)
			if customer != null:
				_send_home(customer)
		&"class_up":
			_arrange()
			banner.celebrate(Balance.CLASSES[_shop.shop_class].name)
			_confetti.emitting = true


func _show_arrival(event: Dictionary) -> void:
	var slot := _free_slot()
	if slot < 0:
		return
	var customer := _enter(event.customer, slot, _door_right if event.source == &"tap" else event.customer % 2 == 0)
	if _inside.size() <= CALM and not event.items.is_empty():
		var item: StringName = event.items.keys()[0]
		var index := shelves.keys().find(item)
		if index >= 0:
			customer.visit(Vector2(layout.cells[index].get_center().x + event.customer * 29 % 50 - 25.0, layout.aisle + 6.0), item)


func _enter(id: int, slot: int, from_right: bool) -> ShopCustomer:
	var customer := _take_customer(id)
	customer.position = layout.door(from_right) + Vector2(0, id * 17 % 30 - 8)
	_occupy(customer, slot)
	return customer


func _occupy(customer: ShopCustomer, slot: int) -> void:
	customer.slot = slot
	if slot >= 0:
		_slots[slot] = 1
		customer.go_to(layout.waiting[slot])


func _free_slot() -> int:
	return _slots.find(0)


func _release(customer: ShopCustomer) -> void:
	if customer.slot >= 0:
		_slots[customer.slot] = 0
		customer.slot = -1


## Pulang ke arah pemain, sehingga tidak menerobos kerumunan.
func _send_home(customer: ShopCustomer) -> void:
	_release(customer)
	_inside.erase(customer.id)
	if _leaving.size() >= LEAVING:
		_store(customer)
		return
	customer.leave(Vector2(customer.position.x + customer.id * 31 % 120 - 40.0, layout.size.y + 128.0 * layout.people))
	_leaving.append(customer)


## Menyamakan orang di layar dengan permainan: siapa di dalam dan siapa dilayani.
func _match_customers(instant: bool) -> void:
	_round += 1
	for i in _tills.size():
		if i >= shown_tills():
			_tills[i].show_progress(0.0)
	for entry in _shop.customers:
		var till: int = entry.till
		var customer: ShopCustomer = _inside.get(entry.id)
		if customer == null:
			var slot := -1 if till >= 0 else _free_slot()
			if till < 0 and slot < 0:
				continue
			customer = _enter(entry.id, slot, entry.id % 2 == 0)
		customer.seen_at = _round
		if till >= 0 and till < ShopLayout.TILLS:
			if customer.till != till:
				customer.till = till
				_release(customer)
				customer.mode = ShopCustomer.Mode.WAITING
				customer.go_to(layout.serve_spots[till])
			_tills[till].show_progress(entry.progress)
		if instant:
			customer.snap()
	for id: int in _inside.keys():
		if _inside[id].seen_at != _round:
			_send_home(_inside[id])
	var rest := _shop.customers.size() - _inside.size()
	if unseen != rest:
		unseen = rest
		_more.visible = rest > 0
		_more.queue_redraw()


func _refresh() -> void:
	for id: StringName in shelves:
		var shelf: ShopShelf = shelves[id]
		shelf.show_level(_shop.levels[id])
		if shelf.locked:
			shelf.show_price(Format.rupiah(_shop.cost(id)), _shop.can_buy(id))
	if _tills[shown_tills() - 1].visible == false or (shown_tills() < _tills.size() and _tills[shown_tills()].visible):
		_place_crowd()
		_arrange_tills()
	var quick: bool = _shop.levels[&"kasir"] >= ShopTill.FAST_LEVEL
	if _tills[0].fast != quick:
		_arrange_tills()
	for i in _promoters.size():
		_promoters[i].visible = _shop.levels[&"karyawan"] >= PROMOTER_LEVELS[i]
	backdrop.show_extras(_shop.levels[&"pesta"], _shop.levels[&"penjaga"])
	if _basket_level != _shop.levels[&"keranjang"]:
		_basket_level = _shop.levels[&"keranjang"]
		_baskets.queue_redraw()
	if signi(_promo_level) != signi(_shop.levels[&"promosi"]) or _promo_level < 0:
		_poster.queue_redraw()
	_promo_level = _shop.levels[&"promosi"]
	var count := Vector2i(_shop.customers.size(), _shop.capacity())
	if _count_text != count:
		_count_text = count
		_counter.queue_redraw()


func _pop_sale(till: int, delta: float) -> void:
	_sale_wait[till] -= delta
	if _pending[till] == 0 or _sale_wait[till] > 0.0:
		return
	_sale_wait[till] = SALE_SECONDS if shown_tills() == 1 else SALE_SECONDS_BUSY
	money_shown += _pending[till]
	effects.sale(_tills[till].cash_point(), _pending[till], _pending_rush[till])
	_pending[till] = 0
	_tills[till].ring_up()
	_cashiers[till].reach()


func _set_rush(value: bool, instant: bool) -> void:
	rush = value
	backdrop.set_rush(value, instant)
	_confetti.emitting = value or banner.is_celebrating()
	for person in _cashiers + _promoters:
		person.cheering = value


# --- Menyusun adegan ---

func _arrange() -> void:
	_style = ShopStyle.of(_shop.shop_class)
	layout.arrange(size, shown_tills())
	backdrop.arrange(layout, _style, Balance.CLASSES[_shop.shop_class].name)
	banner.arrange(layout)
	effects.bounds = layout.size
	var index := 0
	for shelf: ShopShelf in shelves.values():
		shelf.place(layout.cells[index], _style)
		index += 1
	_arrange_tills()
	for i in _promoters.size():
		var promoter := _promoters[i]
		promoter.dress_up(ShopLook.employee(i + 1, _style.apron), layout.people)
		promoter.position = Vector2(32.0 if i == 0 else layout.size.x - 32.0, layout.aisle + 58.0 * layout.people)
		promoter.scale.x *= 1.0 if i == 0 else -1.0
		promoter.set_held(&"toa")
		promoter.cheering = rush
	_poster.position = Vector2(30, layout.aisle + 118.0 * layout.people)
	_baskets.position = Vector2(layout.size.x - 32.0, layout.aisle + 118.0 * layout.people)
	for part: Node2D in [_poster, _baskets]:
		part.scale = Vector2.ONE * layout.people
		part.queue_redraw()
	_counter.position = Vector2(8, layout.strip_bottom * 0.5)
	_more.position = Vector2(layout.size.x - 74.0, layout.floor_top + 26.0)
	_confetti.position = Vector2(layout.size.x / 2.0, (layout.floor_top + layout.size.y) / 2.0 - 100.0)
	_confetti.emission_rect_extents = Vector2(layout.size.x / 2.0, (layout.size.y - layout.floor_top) / 2.0)
	_count_text = Vector2i(-1, -1)
	_place_crowd()
	_refresh()


func _arrange_tills() -> void:
	var quick: bool = _shop.levels[&"kasir"] >= ShopTill.FAST_LEVEL
	for i in _tills.size():
		var open := i < shown_tills()
		_tills[i].visible = open
		_cashiers[i].visible = open
		_tills[i].position = layout.till_spots[i]
		_tills[i].dress(_style, quick, layout.till_scale)
		_cashiers[i].dress_up(ShopLook.owner(_style.apron) if i == 0 else ShopLook.employee(i + 2, _style.apron), layout.people)
		_cashiers[i].position = layout.worker_spots[i]
		_cashiers[i].face(1)
		_cashiers[i].cheering = rush


## Semua orang langsung berdiri di tempatnya, misalnya setelah ukuran layar berubah.
func _place_crowd() -> void:
	layout.arrange(size, shown_tills())
	for customer: ShopCustomer in _inside.values() + _leaving:
		_store(customer)
	_inside.clear()
	_leaving.clear()
	_slots.resize(layout.waiting.size())
	_slots.fill(0)
	unseen = -1
	_match_customers(true)


func _take_customer(id: int) -> ShopCustomer:
	var customer: ShopCustomer
	if _spare.is_empty():
		customer = ShopCustomer.new()
		customer.picked.connect(_on_picked)
		_people.add_child(customer)
	else:
		customer = _spare.pop_back()
	customer.start(id, ShopCrowd.pick(id), layout.people)
	_inside[id] = customer
	return customer


func _store(customer: ShopCustomer) -> void:
	customer.hide()
	_spare.append(customer)


func _on_picked(customer: ShopCustomer) -> void:
	var shelf: ShopShelf = shelves[customer.item]
	effects.pick(customer.item, shelf.center(), customer.position + Vector2(0, -50.0 * layout.people))


func _prepare_confetti() -> void:
	_confetti.emitting = false
	_confetti.amount = 40
	_confetti.lifetime = 3.2
	_confetti.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_confetti.direction = Vector2.DOWN
	_confetti.spread = 25.0
	_confetti.gravity = Vector2(0, 40)
	_confetti.initial_velocity_min = 90.0
	_confetti.initial_velocity_max = 170.0
	_confetti.angular_velocity_min = -160.0
	_confetti.angular_velocity_max = 160.0
	_confetti.scale_amount_min = 8.0
	_confetti.scale_amount_max = 13.0
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75])
	colors.colors = PackedColorArray(ShopBackdrop.FLAGS.slice(0, 4))
	colors.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	_confetti.color_initial_ramp = colors
	# Muncul dan hilang perlahan, di belakang rak dan orang supaya tulisan tetap terbaca.
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.15, 0.75, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	_confetti.color_ramp = fade


# --- Gambar kecil ---

## Tumpukan keranjang bertambah tinggi bersama tingkatnya.
func _paint_baskets(ci: ShopBrush) -> void:
	if _basket_level < 1:
		return
	ShopArt.oval(ci, Vector2.ZERO, Vector2(30, 7), ShopArt.SHADOW, 0.0)
	for i in mini(7, 1 + _basket_level / 2):
		var y := -i * 10.0
		ShopArt.shape(ci, PackedVector2Array([Vector2(-26, y - 24), Vector2(26, y - 24), Vector2(21, y), Vector2(-21, y)]),
				Color("3fa37a") if i % 2 == 0 else Color("e2574c"))
		ci.draw_line(Vector2(-23, y - 15), Vector2(23, y - 15), Color(1, 1, 1, 0.6), 2.0)


func _paint_poster(ci: ShopBrush) -> void:
	if _shop == null or _shop.levels[&"promosi"] < 1:
		return
	ShopArt.oval(ci, Vector2.ZERO, Vector2(30, 7), ShopArt.SHADOW, 0.0)
	for x in [-20.0, 20.0]:
		ci.draw_line(Vector2(x, 0), Vector2(x * 0.8, -40), ShopArt.LINE, 5.0)
	ShopArt.block(ci, Rect2(-31, -92, 62, 72), ShopTheme.RED, 6)
	ci.draw_colored_polygon(ShopArt.star(Vector2(0, -56), 28, 21, 12), ShopTheme.YELLOW)
	ShopArt.text(ci, "%", Vector2(0, -56), 34, ShopTheme.RED)


## Isi toko dan kapasitasnya, selalu terlihat di pojok.
func _paint_counter(ci: ShopBrush) -> void:
	var words := "%d/%d" % [_count_text.x, _count_text.y]
	var full := _count_text.x >= _count_text.y
	var wide := ShopArt.text_width("%d/%d" % [_count_text.y, _count_text.y], 24) + 46.0
	ShopArt.block(ci, Rect2(0, -17, wide, 34), ShopTheme.YELLOW if full else ShopTheme.CARD, 10)
	ShopArt.oval(ci, Vector2(20, 7), Vector2(10, 6), Color("2f8fc0"), 2.0)
	ShopArt.oval(ci, Vector2(20, -5), Vector2(7, 7), ShopLook.SKINS[1], 2.0)
	ShopArt.text(ci, words, Vector2(wide / 2.0 + 14.0, 0), 24, ShopTheme.INK)


func _paint_more(ci: ShopBrush) -> void:
	var words := "+%d lagi" % unseen
	var wide := ShopArt.text_width(words, 26) + 24.0
	ShopArt.block(ci, Rect2(-wide / 2.0, -19, wide, 38), ShopTheme.YELLOW, 12)
	ShopArt.text(ci, words, Vector2.ZERO, 26, ShopTheme.INK)
