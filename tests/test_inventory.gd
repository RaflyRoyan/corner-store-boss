extends "res://tests/test_case.gd"


func test_oldest_first() -> void:
	var inv := Inventory.new()
	inv.add(&"roti", 2, 4000, 1)
	inv.add(&"roti", 2, 4000, 2)
	check(inv.restock(&"roti", 4) == 4, "4 pindah ke rak")
	var lots := inv.take(&"roti", 3)
	check(lots.size() == 2, "dua kelompok")
	check(lots[0].day == 1 and lots[0].qty == 2, "2 dari hari 1")
	check(lots[1].day == 2 and lots[1].qty == 1, "1 dari hari 2")
	check(inv.shelf(&"roti") == 1, "sisa 1")


func test_restock_respects_allocation() -> void:
	var inv := Inventory.new()
	inv.add(&"mi", 50, 2800, 1)
	check(inv.restock(&"mi", 50) == 10, "berhenti di jatah 10")
	check(inv.warehouse(&"mi") == 40, "sisa di gudang")


func test_expiry() -> void:
	var inv := Inventory.new()
	inv.add(&"roti", 5, 4000, 1)
	inv.add(&"beras", 5, 13000, 1)
	inv.restock(&"roti", 2)
	check(inv.expire(2).is_empty(), "belum kedaluwarsa hari 2")
	var gone := inv.expire(3)
	check(gone[&"roti"].qty == 5 and gone[&"roti"].cost == 20000, "rak dan gudang dibuang")
	check(inv.total(&"roti") == 0, "roti habis")
	inv.expire(1000)
	check(inv.total(&"beras") == 5, "beras awet")


func test_allocation() -> void:
	var inv := Inventory.new()
	check(not inv.set_allocation(&"mi", 11, 80), "di atas kapasitas")
	check(not inv.set_allocation(&"mi", -1, 80), "negatif")
	check(inv.allocation(&"mi") == 10, "tidak berubah")
	inv.add(&"mi", 10, 2800, 1)
	inv.restock(&"mi", 10)
	check(inv.set_allocation(&"mi", 4, 80), "boleh turun")
	check(inv.shelf(&"mi") == 4 and inv.warehouse(&"mi") == 6, "kelebihan ke gudang")
	check(inv.total(&"mi") == 10, "tidak ada yang hilang")


func test_put_back() -> void:
	var inv := Inventory.new()
	inv.add(&"susu", 1, 5500, 1)
	inv.add(&"susu", 3, 5500, 2)
	inv.restock(&"susu", 4)
	inv.put_back(&"susu", inv.take(&"susu", 2))
	check(inv.shelf(&"susu") == 4, "jumlah pulih")
	var lots := inv.take(&"susu", 4)
	check(lots.size() == 2, "kelompok digabung lagi")
	check(lots[0].day == 1 and lots[0].qty == 1, "urutan umur pulih")


func test_arrears() -> void:
	var state := ShopState.new_game(1)
	state.arrears = 30000
	var before := state.cash
	state.receive_cash(50000)
	check(state.arrears == 0, "tunggakan lunas")
	check(state.cash == before + 20000, "sisanya jadi uang")


func test_new_game() -> void:
	var state := ShopState.new_game(1)
	check(state.day == 1 and state.cash == 1000000, "hari dan uang awal")
	check(state.reputation == 3.0, "reputasi awal")
	check(state.prices[&"beras"] == 15000, "harga pasar")
	check(state.shelf_capacity() == 80 and state.service_minutes() == 8, "peralatan awal")
	check(state.tasks[&"pemilik"] == &"kasir", "pemilik di kasir")
	check(state.inventory.is_empty(), "stok kosong")
