extends "res://tests/test_case.gd"
## Uji adegan toko. Waktu dijalankan sendiri lewat _process().

var taps: Array[Vector2] = []


func test_every_finger_taps_on_press() -> void:
	var scene := _open(Shop.start(1))
	for finger in 5:
		_touch(finger, Vector2(80 + finger * 120, 300), true)
	check(taps.size() == 5, "lima jari harus lima ketukan, ada %d" % taps.size())
	for finger in 5:
		_touch(finger, Vector2(80 + finger * 120, 300), false)
	check(taps.size() == 5, "melepas jari bukan ketukan")
	scene.free()


func test_same_touch_is_not_counted_twice() -> void:
	var scene := _open(Shop.start(1))
	var at := Vector2(200, 300)
	_touch(0, at, true)
	_mouse(at, InputEvent.DEVICE_ID_EMULATION)
	_mouse(at, 0)
	check(taps.size() == 1, "satu sentuhan menjadi %d ketukan" % taps.size())
	_touch(0, at, false)
	_touch(0, at, true)
	check(taps.size() == 2, "ketukan cepat di tempat sama harus terbaca")
	scene.free()


func test_mouse_taps_on_desktop() -> void:
	var scene := _open(Shop.start(1))
	_mouse(Vector2(200, 300), 0)
	check(taps.size() == 1, "klik harus terbaca")
	scene.free()


func test_tap_answers_at_the_finger_at_once() -> void:
	var shop := Shop.start(1)
	var scene := _open(shop)
	var before: int = scene.people_count()
	scene.show_tap(Vector2(300, 350), shop.tap())
	scene.sync()
	check(scene.effects.count(&"tap") == 1, "riak harus muncul")
	check(scene.effects.nearest(&"tap", Vector2(300, 350)) < 1.0, "riak harus di titik sentuh")
	check(scene.people_count() == before + 1, "pembeli harus langsung muncul dari pintu")
	scene.free()


func test_shown_plus_hidden_is_everyone() -> void:
	for height in [540, 640, 800]:
		var shop := _busy_shop()
		var scene := _open(shop, Vector2(720, height))
		var most := 0
		for i in 400:
			for k in 2:
				shop.tap()
			shop.step()
			scene.sync()
			scene._process(0.1)
			most = maxi(most, shop.customers.size())
			if scene.shown_count() + scene.unseen != shop.customers.size():
				check(false, "langkah %d: %d + %d bukan %d" % [i, scene.shown_count(), scene.unseen, shop.customers.size()])
				break
		check(most >= 50, "uji harus sangat ramai, hanya %d" % most)
		scene.free()


func test_a_full_crowd_fits_and_the_rest_is_counted() -> void:
	for height in [540, 640, 800]:
		var shop := _busy_shop()
		fill_shop(shop)
		var scene := _open(shop, Vector2(720, height))
		check(scene.shown_count() >= 30, "tinggi %d hanya memuat %d orang" % [height, scene.shown_count()])
		check(scene.shown_count() + scene.unseen == shop.customers.size(), "jumlah harus cocok")
		for spot: Vector2 in scene.layout.waiting:
			check(spot.x > 20 and spot.x < 700 and spot.y < height and spot.y > scene.layout.floor_top,
					"tinggi %d: tempat %s di luar lantai" % [height, spot])
		scene.free()


func test_events_are_neither_lost_nor_repeated() -> void:
	var shop := _busy_shop()
	var scene := _open(shop)
	var before := shop.money
	for i in 300:
		shop.tap()
		shop.tap()
		shop.step()
		if i % 4 == 0:
			scene.sync()
			scene.sync()
		scene._process(0.03)
	scene.sync()
	for i in 30:
		scene._process(0.05)
	check(shop.money > before and scene.money_shown == shop.money - before,
			"uang yang muncul %d, seharusnya %d" % [scene.money_shown, shop.money - before])
	scene.free()


func test_sales_are_combined_when_busy() -> void:
	var shop := _busy_shop()
	var scene := _open(shop)
	var most := 0
	for i in 200:
		shop.tap()
		shop.step()
		scene.sync()
		scene._process(0.1)
		most = maxi(most, scene.effects.count(&"sale"))
	check(most > 0 and most <= shop.tills() * 4, "angka uang bertumpuk sampai %d" % most)
	scene.free()


func test_nodes_do_not_grow() -> void:
	var shop := _busy_shop()
	var scene := _open(shop)
	var sizes: Array[int] = []
	for part in 3:
		for i in 300:
			shop.tap()
			shop.step()
			scene.sync()
			scene.show_tap(Vector2(300, 300), 1)
			scene._process(0.1)
		sizes.append(scene.find_children("*", "", true, false).size())
	check(sizes[2] <= sizes[0] + 12, "node bertambah terus: %s" % [sizes])
	scene.free()


func test_new_arrivals_only_use_prepared_looks() -> void:
	var shop := _busy_shop()
	var scene := _open(shop)
	for i in 20:
		shop.tap()
	var baked: int = ShopCrowd.baked
	scene.sync()
	check(ShopCrowd.baked == baked, "pembeli baru tidak boleh menggambar penampilan saat ramai")
	scene.free()


func test_purchases_show_at_once() -> void:
	var shop := Shop.start(1)
	var scene := _open(shop)
	check(scene.shelves[&"susu"].locked and not scene.shelves[&"mi"].locked, "barang terkunci harus tertutup")
	check(scene.shown_tills() == 1 and not scene.has_promoter(), "toko baru punya satu kasir")
	shop.levels[&"susu"] = 1
	shop.levels[&"meja"] = 2
	shop.levels[&"karyawan"] = 1
	var few: int = scene.shelves[&"mi"].goods_shown()
	shop.levels[&"mi"] = 8
	scene.show_purchase(&"susu")
	check(not scene.shelves[&"susu"].locked, "barang harus terbuka")
	check(scene.shown_tills() == 3 and scene.has_promoter(), "kasir dan karyawan harus muncul")
	check(scene.shelves[&"mi"].goods_shown() > few, "rak harus makin penuh")
	check(scene.shelves[&"mi"].level == 8, "tingkat harus tampil")
	scene.free()


func test_full_shop_message_is_single_and_fades() -> void:
	var shop := Shop.start(1)
	var scene := _open(shop)
	for i in 10:
		scene.show_full("Naikkan Kasir cepat")
	check(scene.full_text() == "Naikkan Kasir cepat", "pesan penuh harus tampil")
	for i in 60:
		scene._process(0.05)
	check(scene.full_text() == "", "pesan penuh harus hilang sendiri")
	scene.free()


func test_rush_and_class() -> void:
	var shop := Shop.start(1)
	var scene := _open(shop)
	fill_rush(shop)
	shop.start_rush()
	scene.sync()
	check(scene.rush, "Mode Ramai harus tampil")
	while shop.rush_left > 0.0:
		shop.step()
	scene.sync()
	check(not scene.rush, "Mode Ramai harus berakhir")
	ready_for_class(shop)
	shop.upgrade_class()
	scene.sync()
	scene.show_full("Toko penuh!")
	check(scene.full_text() == "", "pesan penuh tidak boleh menimpa perayaan")
	check(scene.style_class() == 1 and scene.is_celebrating(), "naik kelas harus dirayakan dengan tampilan baru")
	for i in 100:
		scene._process(0.05)
	check(not scene.is_celebrating(), "perayaan harus selesai")
	scene.free()


func test_attach_with_customers_inside() -> void:
	var shop := _busy_shop()
	shop.levels[&"promosi"] = 0
	for i in 20:
		shop.tap()
		shop.step()
	var scene := _open(shop)
	check(scene.shown_count() == shop.customers.size(), "pembeli yang ada harus langsung tampil")
	check(scene.effects.count(&"sale") == 0, "kejadian lama tidak boleh diputar")
	scene.size = Vector2(720, 560)
	check(scene.shown_count() + scene.unseen == shop.customers.size(), "ukuran baru harus tetap cocok")
	scene.free()


func _busy_shop() -> Shop:
	var shop := Shop.start(5)
	for id in shop.levels:
		shop.levels[id] = 25
	shop.levels[&"meja"] = 2
	shop.levels[&"promosi"] = 15
	shop.levels[&"perluasan"] = 26
	shop.levels[&"kasir"] = 14
	return shop


func _open(shop: Shop, area := Vector2(720, 640)) -> ShopScene:
	taps = []
	var scene := ShopScene.new()
	scene.tapped.connect(func(at: Vector2) -> void: taps.append(at))
	tree.root.add_child(scene)
	scene.set_process(false)
	scene.size = area
	scene.setup(shop)
	return scene


## Lewat viewport, seperti di HP.
func _touch(finger: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.pressed = pressed
	event.position = at
	tree.root.push_input(event, true)


func _mouse(at: Vector2, device: int) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.device = device
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		tree.root.push_input(event, true)
