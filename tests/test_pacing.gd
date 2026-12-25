extends "res://tests/test_case.gd"
## Sasaran tempo dari rancangan, dimainkan pemain otomatis dengan aturan asli.
## Setiap test berjalan di proses sendiri. Tabel lengkap: tests/balance_report.gd

const Players := preload("res://tests/players.gd")


func _between(value: float, low: float, high: float, title: String) -> void:
	check(value >= low and value <= high, "%s: %.1f di luar %.1f-%.1f" % [title, value, low, high])


func test_first_ten_minutes() -> void:
	for policy: StringName in [&"murah", &"untung", &"cermat"]:
		for game_seed in [1, 2, 3]:
			var player = Players.create({"policy": policy}, game_seed)
			player.play(600)
			var title := "%s seed %d" % [policy, game_seed]
			_between(player.bought[0].time, 1, 15, title + ", pembelian pertama")
			_between(player.longest_gap(600), 1, 40, title + ", jeda terlama")
			_between(player.first_rush, 30, 90, title + ", Mode Ramai pertama")
			check(player.bought.size() > 100, title + ", banyak pembelian")


func test_first_employee_is_early_and_worthwhile() -> void:
	var player = Players.create({"policy": &"murah"})
	player.play(90)
	check(player.shop.levels[&"karyawan"] > 0, "karyawan pertama dalam 90 detik")
	var shop := Shop.start(1)
	shop.money = shop.cost(&"karyawan")
	var price := shop.money
	shop.buy(&"karyawan")
	check(shop.auto_income_per_second() * 60 > price, "balik modal dalam satu menit tanpa ketukan")
	check(shop.offline_income(4 * 3600) > 50 * price, "berarti saat aplikasi ditutup")


## Pemain cermat, 4 ketukan per detik, sampai Supermarket.
func test_class_times() -> void:
	var player = Players.create({"policy": &"cermat", "stop_class": 3})
	player.play(5400)
	_between(player.idle_share(400), 0.3, 0.5, "bagian tanpa ketukan pada menit 90")
	player.play(6000)
	check(player.class_times.size() == 3, "mencapai Supermarket")
	if player.class_times.size() == 3:
		_between(player.class_times[0] / 60, 8, 12, "Toko Kelontong")
		_between(player.class_times[1] / 60, 35, 50, "Minimarket")
		_between(player.class_times[2] / 60, 120, 180, "Supermarket")


func test_careful_beats_cheapest() -> void:
	var careful = Players.create({"policy": &"cermat", "stop_class": 2})
	var cheap = Players.create({"policy": &"murah", "stop_class": 2})
	careful.play(5400)
	cheap.play(5400)
	check(careful.class_times.size() == 2 and cheap.class_times.size() == 2, "keduanya sampai Minimarket")
	for i in mini(careful.class_times.size(), cheap.class_times.size()):
		check(careful.class_times[i] <= cheap.class_times[i] * 0.85,
				"kelas %d: cermat %.1f, murah %.1f menit" % [i + 1, careful.class_times[i] / 60, cheap.class_times[i] / 60])


## Setiap peningkatan pernah menjadi pilihan terbaik. Penjaga malam hanya berguna
## bagi pemain yang menutup aplikasi, jadi diukur dengan pemain yang sesekali singgah.
func test_every_upgrade_is_sometimes_best() -> void:
	var active = Players.create({"policy": &"untung"})
	active.play(3600)
	var visitor = Players.create({"policy": &"cermat", "session": 300, "away": 7200})
	visitor.play(900)
	for id: StringName in active.shop.levels:
		var by: RefCounted = visitor if id == &"penjaga" else active
		check(by.bought.any(func(e: Dictionary) -> bool: return e.id == id and e.chosen), "%s tidak pernah terbaik" % id)
	# Syarat kelas tidak pernah memaksa: pemain ini memenuhinya tanpa berusaha.
	check(active.class_times.size() == 2, "naik kelas dua kali")
	check(active.bought.all(func(e: Dictionary) -> bool: return e.chosen), "tidak ada pembelian terpaksa")


func test_more_taps_is_faster() -> void:
	var fast = Players.create({"policy": &"cermat", "taps": 8.0})
	var slow = Players.create({"policy": &"cermat", "taps": 4.0})
	var lazy = Players.create({"policy": &"cermat", "quit_taps": true})
	for player in [fast, slow, lazy]:
		player.play(1800)
	check(fast.shop.lifetime > slow.shop.lifetime * 1.1, "8 ketukan: %d lawan %d" % [fast.shop.lifetime, slow.shop.lifetime])
	check(lazy.shop.lifetime < slow.shop.lifetime * 0.7, "mengetuk tetap berarti")
	check(lazy.class_times.size() >= 1, "tanpa ketukan tetap maju")


## Setelah Supermarket selalu ada yang bisa dibeli dan penghasilan terus naik.
func test_after_the_last_class() -> void:
	var player = Players.create({"policy": &"untung"})
	var shop: Shop = player.shop
	for i in range(1, 4):
		for need: Dictionary in shop.class_requirements():
			while shop.levels[need.id] < need.needed:
				shop.money = shop.cost(need.id)
				shop.buy(need.id)
		shop.money = shop.class_cost()
		check(shop.upgrade_class(), "naik ke kelas %d" % i)
	var income: float = player.income()
	for i in 3:
		player.play(600)
		check(player.income() > income, "terus naik")
		income = player.income()
	for id: StringName in Balance.GOODS:
		check(shop.cost(id) > 0, "%s masih bisa naik" % id)
