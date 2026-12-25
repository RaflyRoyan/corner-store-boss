extends "res://tests/test_case.gd"
## Aturan toko versi clicker, satu langkah = 0,1 detik.

const RICH := 1_000_000_000_000_000_000
const UPGRADE_ORDER := [&"kasir", &"meja", &"promosi", &"karyawan", &"perluasan", &"keranjang", &"pesta", &"penjaga"]


func _steps(shop: Shop, count: int) -> void:
	for i in count:
		shop.step()


func _of(events: Array[Dictionary], type: StringName) -> Array[Dictionary]:
	return events.filter(func(e: Dictionary) -> bool: return e.type == type)


## Membeli sampai tingkat `level` dengan uang pinjaman test, lalu mengembalikan uang semula.
func _raise(shop: Shop, id: StringName, level: int) -> void:
	var before := shop.money
	while shop.levels[id] < level:
		shop.money = RICH
		if not shop.buy(id):
			check(false, "%s tidak bisa naik ke %d" % [id, level])
			break
	shop.money = before


## Naik kelas lewat aturan biasa.
func _to_class(shop: Shop, target: int) -> void:
	while shop.shop_class < target:
		for need in shop.class_requirements():
			_raise(shop, need.id, need.needed)
		shop.money = RICH
		if not shop.upgrade_class():
			check(false, "naik kelas gagal")
			return
	shop.money = 0


## Mengetuk seperti pemain, `rate` kali per detik.
func _play(shop: Shop, count: int, rate := 4) -> void:
	for i in count:
		for t in rate * (i + 1) / 10 - rate * i / 10:
			shop.tap()
		shop.step()


func _fill_rush(shop: Shop) -> void:
	for i in 100000:
		if shop.rush_meter >= 1.0:
			return
		shop.tap()
		shop.step()
	check(false, "meteran tidak pernah penuh")


func test_new_shop() -> void:
	var shop := Shop.start(1)
	check(shop.money == 0 and shop.lifetime == 0 and shop.shop_class == 0, "mulai dari nol")
	check(shop.levels.size() == 16, "semua barang dan peningkatan punya tingkat")
	for id: StringName in Balance.GOODS:
		var open := id in [&"beras", &"mi", &"telur"]
		check(shop.levels[id] == int(open) and shop.is_unlocked(id) == open, "%s terbuka=%s" % [id, open])
	for id: StringName in Balance.UPGRADES:
		check(shop.levels[id] == 0 and shop.is_unlocked(id), "%s bisa dibeli sejak awal" % id)
	check(shop.item_price(&"beras") == 15000 and shop.item_price(&"mi") == 3500, "harga warung")
	check(shop.tills() == 1 and shop.capacity() == 8 and not shop.is_full(), "toko kecil dan kosong")
	check(shop.rush_meter == 0.0 and shop.rush_left == 0.0, "Mode Ramai kosong")
	check(shop.take_events().is_empty() and shop.customers.is_empty(), "belum ada kejadian")


func test_tap_brings_a_customer_at_once() -> void:
	var shop := Shop.start(1)
	check(shop.tap() == 1, "satu ketukan satu pembeli")
	check(shop.customers.size() == 1, "pembeli langsung di dalam")
	var c := shop.customers[0]
	check(typeof(c.id) == TYPE_INT and c.till == -1 and c.progress == 0.0, "menunggu")
	check(typeof(c.progress) == TYPE_FLOAT and typeof(c.till) == TYPE_INT, "tipe pembeli")
	var total := 0
	check(not c.items.is_empty(), "membawa barang")
	for id in c.items:
		check(typeof(id) == TYPE_STRING_NAME and shop.is_unlocked(id), "barang terbuka")
		check(typeof(c.items[id]) == TYPE_INT and c.items[id] > 0, "jumlah barang")
		total += c.items[id] * shop.item_price(id)
	check(typeof(c.amount) == TYPE_INT and c.amount == total, "jumlah bayar sesuai barang")
	var events := shop.take_events()
	check(events == [{"type": &"arrive", "customer": c.id, "items": c.items, "source": &"tap"}], "kejadian datang %s" % [events])
	check(shop.money == 0, "belum dibayar")


func test_sale_is_paid_when_service_ends() -> void:
	var shop := Shop.start(3)
	shop.tap()
	var c := shop.customers[0].duplicate(true)
	shop.take_events()
	_steps(shop, Balance.BROWSE_TICKS - 1)
	check(shop.customers[0].till == -1 and shop.take_events().is_empty(), "masih memilih barang")
	shop.step()
	check(shop.take_events() == [{"type": &"serve", "customer": c.id, "till": 0}], "mulai dilayani")
	check(shop.customers[0].till == 0 and is_equal_approx(shop.customers[0].progress, 0.2), "kemajuan")
	_steps(shop, 3)
	check(shop.money == 0 and is_equal_approx(shop.customers[0].progress, 0.8), "belum bayar")
	shop.step()
	check(shop.take_events() == [{"type": &"sale", "customer": c.id, "till": 0, "amount": c.amount, "rush": false}], "penjualan")
	check(shop.money == c.amount and shop.lifetime == c.amount and shop.customers.is_empty(), "uang masuk, pembeli pergi")


func test_amount_is_fixed_on_arrival() -> void:
	var shop := Shop.start(3)
	shop.tap()
	var amount: int = shop.customers[0].amount
	for id: StringName in [&"beras", &"mi", &"telur"]:
		_raise(shop, id, 10)
	_to_class(shop, 1)
	shop.take_events()
	_steps(shop, 30)
	check(_of(shop.take_events(), &"sale")[0].amount == amount, "harga baru tidak mengubah belanja lama")


func test_tap_limit_is_a_rolling_second() -> void:
	var shop := Shop.start(1)
	_raise(shop, &"perluasan", 6)
	var arrived := 0
	for i in 20:
		arrived += shop.tap()
	check(arrived == 12, "12 ketukan pertama, bukan %d" % arrived)
	_steps(shop, 9)
	check(shop.tap() == 0, "belum satu detik")
	shop.step()
	check(shop.tap() == 1, "setelah satu detik boleh lagi")
	# Tidak ada rentang satu detik mana pun yang melebihi batas, termasuk melewati batas detik.
	shop = Shop.start(2)
	_to_class(shop, 1)
	_raise(shop, &"perluasan", 11)
	var per_tick: Array[int] = []
	for i in 200:
		var here := 0
		for t in (i * 7) % 5:
			here += 1 if shop.tap() > 0 else 0
		per_tick.append(here)
		shop.step()
	for i in 190:
		var sum := 0
		for k in 10:
			sum += per_tick[i + k]
		check(sum <= Balance.MAX_TAPS_PER_SECOND, "rentang %d berisi %d" % [i, sum])


func test_full_shop() -> void:
	var shop := Shop.start(1)
	for i in 8:
		check(shop.tap() == 1, "pembeli %d masuk" % i)
	check(shop.is_full() and shop.tap() == 0 and shop.customers.size() == 8, "penuh")
	_raise(shop, &"perluasan", 1)
	check(shop.capacity() == 10 and not shop.is_full(), "perluasan langsung berlaku")
	# Ketukan saat penuh tidak menghabiskan jatah: baru 8 yang terpakai.
	check(shop.tap() == 1 and shop.tap() == 1 and shop.is_full(), "dua tempat baru terisi")


func test_partial_tap() -> void:
	# 12 ketukan x 2,8 = 33,6 pembeli; sisa 0,6 dibawa ke ketukan berikutnya.
	for spare: int in [3, 1]:
		var shop := Shop.start(1)
		_to_class(shop, 2)
		_raise(shop, &"promosi", 18)
		_raise(shop, &"perluasan", 13)
		check(is_equal_approx(shop.effect(&"promosi", 18), 2.8) and shop.capacity() == 34, "2,8 pembeli per ketukan")
		if spare == 3:
			_raise(shop, &"perluasan", 14)
		# Tanpa pembeli otomatis yang ikut mengisi tempat.
		shop.levels[&"karyawan"] = 0
		var total := 0
		for i in 12:
			total += shop.tap()
		check(total == 33, "33 pembeli, bukan %d" % total)
		_steps(shop, 10)
		shop.take_events()
		check(shop.tap() == spare and shop.is_full(), "hanya %d yang muat" % spare)
		check(_of(shop.take_events(), &"arrive").size() == spare, "kejadian datang sebanyak yang muat")


func test_promotion_fractions_add_up() -> void:
	var shop := Shop.start(1)
	_to_class(shop, 1)
	_raise(shop, &"promosi", 3)
	_raise(shop, &"perluasan", 11)
	var total := 0
	for i in 10:
		total += shop.tap()
	check(total == 13, "10 ketukan x 1,3 = 13, bukan %d" % total)


func test_employees_bring_customers_exactly() -> void:
	var shop := Shop.start(1)
	_steps(shop, 100)
	check(shop.customers.is_empty(), "tanpa karyawan tidak ada yang datang")
	_raise(shop, &"karyawan", 1)
	shop.take_events()
	var rate := shop.effect(&"karyawan", 1)
	_steps(shop, 10000)
	var arrivals := _of(shop.take_events(), &"arrive")
	# MAX_EVENTS membatasi daftar, jadi dihitung lewat nomor pembeli.
	check(arrivals.back().source == &"auto", "sumber otomatis")
	check(arrivals.back().customer == roundi(rate * 1000), "tepat %d pembeli, bukan %d" % [roundi(rate * 1000), arrivals.back().customer])


func test_auto_customers_wait_for_space() -> void:
	var shop := Shop.start(1)
	_raise(shop, &"karyawan", 6)
	for i in 300:
		for t in 3:
			shop.tap()
		shop.step()
		check(shop.customers.size() <= shop.capacity(), "tidak pernah melebihi kapasitas")


func test_served_in_order_by_several_tills() -> void:
	var shop := Shop.start(4)
	_to_class(shop, 2)
	_raise(shop, &"meja", 2)
	check(shop.tills() == 3, "tiga kasir")
	shop.take_events()
	var served := []
	var used := {}
	for i in 600:
		for t in 2:
			shop.tap()
		shop.step()
		var busy := {}
		for c in shop.customers:
			if c.till >= 0:
				check(not busy.has(c.till) and c.till < 3, "satu pembeli per kasir")
				busy[c.till] = true
			check(c.progress >= 0.0 and c.progress <= 1.0, "kemajuan 0-1")
		for e in shop.take_events():
			if e.type == &"serve":
				served.append(e.customer)
				used[e.till] = true
	var sorted := served.duplicate()
	sorted.sort()
	check(served == sorted and served.size() > 100, "urut kedatangan")
	check(used.size() == 3, "semua kasir dipakai")
	var ids := shop.customers.map(func(c: Dictionary) -> int: return c.id)
	sorted = ids.duplicate()
	sorted.sort()
	check(ids == sorted, "customers urut kedatangan")


## Kecepatan yang bukan kelipatan langkah tetap menghasilkan jumlah yang tepat.
func test_till_speed_is_not_rounded() -> void:
	var shop := Shop.start(4)
	_raise(shop, &"kasir", 3)
	_raise(shop, &"perluasan", 6)
	check(is_equal_approx(shop.effect(&"kasir", 3), 2.9), "2,9 per detik")
	_play(shop, 100, 12)
	shop.take_events()
	_play(shop, 1000, 12)
	var sales := _of(shop.take_events(), &"sale").size()
	check(absi(sales - 290) <= 1, "290 penjualan dalam 100 detik, bukan %d" % sales)


func test_nobody_leaves_unserved() -> void:
	var shop := Shop.start(9)
	var arrived := []
	var sold := []
	for i in 1500:
		if i < 1000 and i % 2 == 0:
			shop.tap()
		shop.step()
		for e in shop.take_events():
			if e.type == &"arrive":
				arrived.append(e.customer)
			elif e.type == &"sale":
				sold.append(e.customer)
	check(shop.customers.is_empty() and arrived == sold, "semua yang datang membayar")


func test_rush() -> void:
	var shop := Shop.start(5)
	check(not shop.start_rush(), "belum penuh")
	var need: int = Balance.CLASSES[0].rush
	shop.tap()
	_steps(shop, 25)
	check(is_equal_approx(shop.rush_meter, 1.0 / need), "terisi per pembeli")
	while shop.rush_meter < (need - 1.5) / need and shop._tick < 5000:
		shop.tap()
		shop.step()
	check(shop.rush_meter < 1.0 and not shop.start_rush(), "kurang satu pembeli")
	_fill_rush(shop)
	check(_of(shop.take_events(), &"rush_ready") == [{"type": &"rush_ready"}], "siap sekali")
	_play(shop, 50)
	check(shop.rush_meter == 1.0 and _of(shop.take_events(), &"rush_ready").is_empty(), "tetap penuh")
	check(shop.start_rush(), "mulai")
	check(shop.rush_left == 10.0 and shop.rush_meter == 0.0, "10 detik")
	check(not shop.start_rush(), "tidak bisa dua kali")
	check(shop.take_events() == [{"type": &"rush_start"}], "kejadian mulai")
	var sales := 0
	for i in 100:
		check(shop.rush_left > 0.0, "masih ramai pada langkah %d" % i)
		var amounts := {}
		for c in shop.customers:
			amounts[c.id] = c.amount
		var before := shop.money
		shop.tap()
		shop.step()
		var paid := 0
		for e in shop.take_events():
			if e.type == &"sale":
				check(e.rush and e.amount == 2 * amounts[e.customer], "dua kali lipat")
				paid += e.amount
				sales += 1
			elif e.type == &"rush_end":
				check(i == 99, "berakhir tepat waktu")
		check(shop.money == before + paid, "uang sesuai")
	check(sales > 10 and shop.rush_left == 0.0 and shop.rush_meter == 0.0, "tidak terisi selama ramai")
	_play(shop, 20)
	check(_of(shop.take_events(), &"sale").all(func(e: Dictionary) -> bool: return not e.rush), "kembali biasa")
	check(shop.rush_meter > 0.0, "terisi lagi")


func test_rush_brings_more_customers() -> void:
	var shop := Shop.start(5)
	_raise(shop, &"perluasan", 6)
	_fill_rush(shop)
	_steps(shop, 200)
	shop.start_rush()
	var total := 0
	for i in 10:
		total += shop.tap()
	check(total == 15, "10 ketukan x 1,5 = 15, bukan %d" % total)


func test_pesta_makes_rush_longer() -> void:
	var shop := Shop.start(5)
	_raise(shop, &"pesta", 1)
	_fill_rush(shop)
	shop.start_rush()
	check(is_equal_approx(shop.rush_left, 11.5), "11,5 detik")
	_steps(shop, 114)
	check(shop.rush_left > 0.0, "belum selesai")
	shop.step()
	check(shop.rush_left == 0.0, "selesai")


func test_costs_and_refusals() -> void:
	var shop := Shop.start(1)
	for id: StringName in shop.levels:
		var price := shop.cost(id)
		check(price > 0, "%s punya biaya" % id)
		shop.money = price - 1
		var before := shop.to_dict()
		check(not shop.can_buy(id) and not shop.buy(id), "%s ditolak" % id)
		check(shop.to_dict() == before, "%s: penolakan tanpa akibat" % id)
		shop.money = price + 5
		var level: int = shop.levels[id]
		check(shop.can_buy(id) and shop.buy(id), "%s dibeli" % id)
		check(shop.money == 5 and shop.levels[id] == level + 1, "%s: uang dan tingkat" % id)
		check(shop.cost(id) > price or shop.cost(id) == -1 or level == 0, "%s: biaya naik" % id)
	check(shop.lifetime == 0, "membeli tidak menambah penghasilan total")
	check(shop.cost(&"tidak ada") == -1 and not shop.buy(&"tidak ada") and not shop.can_buy(&"tidak ada"), "id asing")
	check(not shop.is_unlocked(&"tidak ada") and shop.max_level(&"tidak ada") == 0, "id asing terkunci")


func test_costs_are_easy_to_read() -> void:
	var shop := Shop.start(1)
	check(Shop._tidy(1234567.0) == 1230000 and Shop._tidy(999.4) == 999, "tiga angka pertama")
	shop.levels[&"mi"] = 10
	var exact: float = Balance.GOODS[&"mi"].cost * 10 * pow(Balance.GOODS_GROWTH, 9)
	check(absf(shop.cost(&"mi") / exact - 1.0) < 0.006, "pembulatan kecil")


func test_unlock() -> void:
	var shop := Shop.start(1)
	check(shop.cost(&"roti") == Balance.GOODS[&"roti"].unlock, "biaya membuka")
	_raise(shop, &"roti", 1)
	check(shop.is_unlocked(&"roti") and shop.item_price(&"roti") == 6000, "roti dijual")
	var found := false
	for i in 400:
		shop.tap()
		shop.step()
		for c in shop.customers:
			check(not c.items.has(&"susu"), "barang terkunci tidak pernah dibawa")
			found = found or c.items.has(&"roti")
	check(found, "roti dibeli orang")


func test_price_growth_and_milestones() -> void:
	var shop := Shop.start(1)
	check(shop.effect(&"mi", 1) == 3500.0 and shop.effect(&"mi", 2) == 4000.0, "contoh pada rancangan")
	for id: StringName in Balance.GOODS:
		for level: int in range(1, Balance.GOODS_MAX.back()):
			var now := shop.effect(id, level)
			var next := shop.effect(id, level + 1)
			check(next > now, "%s naik pada tingkat %d" % [id, level])
			if level + 1 in Balance.MILESTONES:
				check(next > now * 2.0, "%s melonjak pada tingkat %d" % [id, level + 1])
	_raise(shop, &"mi", 10)
	check(shop.item_price(&"mi") == int(shop.effect(&"mi", 10)) and shop.item_price(&"mi") == 16000, "harga tingkat 10")


func test_max_levels_per_class() -> void:
	var shop := Shop.start(1)
	for step_class in 4:
		_to_class(shop, step_class)
		for id: StringName in shop.levels:
			var top: int = Balance.GOODS_MAX[step_class] if Balance.GOODS.has(id) else Balance.UPGRADES[id].max[step_class]
			check(shop.max_level(id) == top, "%s maksimal %d di kelas %d" % [id, top, step_class])
			_raise(shop, id, top)
			shop.money = RICH
			var before := shop.to_dict()
			check(shop.cost(id) == -1 and not shop.can_buy(id) and not shop.buy(id), "%s mentok" % id)
			check(shop.to_dict() == before, "%s tidak berubah" % id)


func test_effects_match_behaviour() -> void:
	var shop := Shop.start(1)
	_to_class(shop, 3)
	for id: StringName in UPGRADE_ORDER:
		check(shop.effect(id, 2) > shop.effect(id, 1) and shop.effect(id, 1) > shop.effect(id, 0), "%s membaik" % id)
	_raise(shop, &"perluasan", 20)
	_raise(shop, &"meja", 2)
	check(shop.capacity() == int(shop.effect(&"perluasan", shop.levels[&"perluasan"])), "kapasitas")
	check(shop.tills() == int(shop.effect(&"meja", 2)), "kasir")


func test_basket() -> void:
	var units := []
	for level in [0, 5]:
		var shop := Shop.start(12)
		_raise(shop, &"keranjang", level)
		shop.take_events()
		var total := 0
		var people := 0
		for i in 6000:
			if i % 5 == 0:
				people += shop.tap()
			shop.step()
			for e in shop.take_events():
				if e.type == &"arrive":
					for id in e.items:
						total += e.items[id]
		units.append(float(total) / people)
	check(absf(units[1] / units[0] - 1.5) < 0.08, "50%% lebih banyak barang: %s" % [units])


func test_class_upgrade() -> void:
	var shop := Shop.start(1)
	check(shop.class_cost() == Balance.CLASSES[1].cost, "biaya kelas")
	shop.money = RICH
	check(not shop.can_upgrade_class() and not shop.upgrade_class() and shop.shop_class == 0, "syarat belum terpenuhi")
	var needs := shop.class_requirements()
	check(needs.size() == Balance.CLASSES[1].needs.size(), "jumlah syarat")
	for need in needs:
		check(typeof(need.id) == TYPE_STRING_NAME and need.have == shop.levels[need.id] and need.needed > need.have, "isi syarat")
		check(need.needed <= shop.max_level(need.id), "%s bisa dicapai" % need.id)
		_raise(shop, need.id, need.needed)
	shop.money = shop.class_cost() - 1
	check(not shop.can_upgrade_class() and not shop.upgrade_class(), "uang kurang")
	shop.money += 8
	var price := shop.item_price(&"mi")
	shop.take_events()
	check(shop.can_upgrade_class() and shop.upgrade_class(), "naik kelas")
	check(shop.money == 7 and shop.shop_class == 1, "dibayar")
	check(shop.take_events() == [{"type": &"class_up"}], "kejadian")
	check(shop.item_price(&"mi") == price * 2, "pendapatan berlipat")
	_to_class(shop, 3)
	shop.money = RICH
	check(shop.class_cost() == -1 and shop.class_requirements().is_empty(), "kelas tertinggi")
	check(not shop.can_upgrade_class() and not shop.upgrade_class() and shop.money == RICH, "tidak ada kelas berikutnya")


## Meteran yang sudah terisi tidak menyusut saat kebutuhannya membesar di kelas baru.
func test_class_up_keeps_the_meter() -> void:
	var shop := Shop.start(1)
	_fill_rush(shop)
	_to_class(shop, 1)
	check(shop.rush_meter == 1.0 and shop.start_rush(), "tetap penuh")


func test_auto_income_matches_play() -> void:
	var shop := Shop.start(8)
	# 3% pembeli tidak memilih apa pun, lalu mengambil satu barang acak rata-rata Rp4.800.
	check(is_equal_approx(shop.average_amount(), 8400.0 + 0.03 * 4800.0), "rata-rata belanja awal")
	check(shop.auto_income_per_second() == 0.0, "tanpa karyawan 0")
	# Dibatasi karyawan, kasir, lalu tempat.
	for setup: Dictionary in [{&"karyawan": 1}, {&"karyawan": 6, &"keranjang": 3, &"air": 5},
			{&"karyawan": 12, &"promosi": 3}]:
		shop = Shop.start(8)
		if setup.get(&"karyawan") == 12:
			_to_class(shop, 1)
		for id: StringName in setup:
			_raise(shop, id, setup[id])
		_steps(shop, 300)
		var before := shop.lifetime
		_steps(shop, 40000)
		var real := (shop.lifetime - before) / 4000.0
		check(absf(real / shop.auto_income_per_second() - 1.0) < 0.04,
				"%s: nyata %.0f, perkiraan %.0f" % [setup, real, shop.auto_income_per_second()])


func test_income_per_second() -> void:
	var shop := Shop.start(8)
	check(shop.income_per_second() == 0.0, "awal 0")
	_play(shop, 600)
	var before := shop.lifetime
	_play(shop, Balance.INCOME_TICKS)
	check(is_equal_approx(shop.income_per_second(), (shop.lifetime - before) * 10.0 / Balance.INCOME_TICKS), "rata-rata nyata")
	_steps(shop, 200)
	check(shop.income_per_second() == 0.0, "kembali 0")


func test_offline_income() -> void:
	var shop := Shop.start(8)
	check(shop.offline_income(10000) == 0, "tanpa karyawan 0")
	_raise(shop, &"karyawan", 2)
	var auto := shop.auto_income_per_second()
	check(absi(shop.offline_income(1000) - int(auto * 0.2 * 1000)) <= 1, "bagian awal 20%")
	_raise(shop, &"penjaga", 2)
	check(absi(shop.offline_income(1000) - int(auto * 0.3 * 1000)) <= 1, "penjaga menaikkan bagian")
	check(shop.offline_income(0) == 0 and shop.offline_income(-5) == 0, "nol dan negatif")
	check(shop.offline_income(-9223372036854775807 - 1) == 0, "negatif besar")
	var most := shop.offline_income(4 * 3600)
	check(most > shop.offline_income(4 * 3600 - 60) and most == shop.offline_income(4 * 3600 + 1), "batas 4 jam")
	check(most == shop.offline_income(9223372036854775807), "angka sangat besar")
	check(shop.money == 0 and shop.lifetime == 0, "menghitung saja")
	shop.collect_offline(-100)
	check(shop.money == 0, "jam mundur tidak mengubah uang")
	check(shop.collect_offline(3600) == shop.offline_income(3600), "nilai yang diambil")
	check(shop.money == shop.offline_income(3600) and shop.lifetime == shop.money, "ditambahkan")


func test_offline_excludes_rush() -> void:
	var shop := Shop.start(8)
	_raise(shop, &"karyawan", 2)
	_fill_rush(shop)
	var before := shop.offline_income(3600)
	shop.start_rush()
	check(shop.offline_income(3600) == before, "Mode Ramai tidak dihitung")


func test_bottleneck() -> void:
	var shop := Shop.start(8)
	check(shop.bottleneck() == &"promosi", "toko kosong butuh pembeli")
	for i in 8:
		shop.tap()
	check(shop.bottleneck() == &"kasir", "penuh karena kasir")
	_raise(shop, &"kasir", 6)
	_raise(shop, &"meja", 1)
	check(shop.bottleneck() == &"perluasan", "penuh karena sempit")


func test_events_do_not_grow_forever() -> void:
	var shop := Shop.start(1)
	_play(shop, 8000, 4)
	var events := shop.take_events()
	check(events.size() == Balance.MAX_EVENTS, "dibatasi %d" % events.size())
	var last: int = events.back().customer
	check(last > 1000 and shop.take_events().is_empty(), "yang terbaru disimpan, lalu kosong")


## Pemain acak yang sangat lama: uang selalu = penghasilan - belanja.
func test_money_ledger() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var shop := Shop.start(77)
	var income := 0
	var spent := 0
	for i in 60000:
		for t in rng.randi_range(0, 2):
			shop.tap()
		shop.step()
		for e in shop.take_events():
			if e.type == &"sale":
				income += e.amount
		if i % 5 == 0:
			var id: StringName = shop.levels.keys()[rng.randi() % 16]
			var price := shop.cost(id)
			if shop.buy(id):
				spent += price
		if i % 100 == 0:
			var price := shop.class_cost()
			if shop.upgrade_class():
				spent += price
			shop.start_rush()
		if i % 5000 == 0:
			income += shop.collect_offline(rng.randi_range(-100, 1000))
		if shop.money != income - spent or shop.lifetime != income or shop.money < 0:
			check(false, "selisih pada langkah %d" % i)
			return
	check(spent > 1000000, "banyak belanja")


func test_same_seed_same_game() -> void:
	var results := []
	for game_seed in [5, 5, 6]:
		var shop := Shop.start(game_seed)
		_raise(shop, &"karyawan", 3)
		_play(shop, 2000)
		results.append(shop.to_dict())
	check(results[0] == results[1], "hasil sama")
	check(results[0].money != results[2].money, "seed lain berbeda")


func test_money_never_overflows() -> void:
	var shop := Shop.start(1)
	_to_class(shop, 3)
	for id: StringName in shop.levels:
		for i in 500:
			if shop.cost(id) < 0:
				break
			check(shop.cost(id) <= Balance.MAX_MONEY / 4, "%s: biaya %d masuk akal" % [id, shop.cost(id)])
			shop.levels[id] += 1
	check(shop.offline_income(99999) > 0 and shop.offline_income(99999) < Balance.MAX_MONEY, "luring aman")
	shop.money = Balance.MAX_MONEY - 1
	shop.lifetime = Balance.MAX_MONEY - 1
	_play(shop, 100, 12)
	check(shop.money == Balance.MAX_MONEY and shop.lifetime == Balance.MAX_MONEY, "berhenti di batas")
	shop.collect_offline(99999)
	check(shop.money == Balance.MAX_MONEY, "luring berhenti di batas")
	# Satu bulan penuh pada tingkat tertinggi tetap di bawah batas.
	check(shop.income_per_second() * 2 * 86400 * 30 < Balance.MAX_MONEY, "batas jauh: %.0f/detik" % shop.income_per_second())


## 60 pembeli di dalam toko, semua tingkat maksimal, 12 ketukan per detik.
func test_step_is_fast() -> void:
	var shop := Shop.start(1)
	_to_class(shop, 3)
	for id: StringName in shop.levels:
		_raise(shop, id, shop.max_level(id))
	_play(shop, 100, 12)
	check(shop.customers.size() >= 50, "toko ramai: %d" % shop.customers.size())
	# Diambil yang terbaik dari beberapa kali, karena test lain berjalan bersamaan.
	var best := INF
	for round in 10:
		var begin := Time.get_ticks_usec()
		_play(shop, 200, 12)
		best = minf(best, (Time.get_ticks_usec() - begin) / 200.0)
	print("satu langkah: %.1f us" % best)
	check(best < 200.0, "satu langkah %.1f us" % best)
