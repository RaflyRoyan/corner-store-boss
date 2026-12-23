extends "res://tests/test_case.gd"


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return rng


func test_buy_chance() -> void:
	check(is_equal_approx(Demand.buy_chance(1000, 1000), 0.8), "harga pasar")
	check(is_equal_approx(Demand.buy_chance(900, 1000), 1.0), "diskon")
	check(is_zero_approx(Demand.buy_chance(1400, 1000)), "terlalu mahal")
	check(Demand.buy_chance(9000, 1000) == 0.0, "tidak negatif")


func test_customer_count() -> void:
	check(Demand.customer_count(3.0, &"") == 40, "normal")
	check(Demand.customer_count(3.0, &"hujan") == 28, "hujan")
	check(Demand.customer_count(3.0, &"gajian") == 56, "gajian")
	check(Demand.customer_count(5.0, &"") == 56, "reputasi tinggi")


func test_arrivals() -> void:
	var minutes := Demand.arrival_minutes(10000, _rng())
	check(minutes.size() == 10000, "jumlah")
	var rush := 0
	for i in minutes.size():
		var m := minutes[i]
		if m < 0 or m > 719 or (i > 0 and m < minutes[i - 1]):
			check(false, "rentang atau urutan salah")
			return
		if (m >= 180 and m < 300) or (m >= 480 and m < 600):
			rush += 1
	var ratio := (rush / 240.0) / ((10000 - rush) / 480.0)
	check(ratio > 1.8 and ratio < 2.2, "jam ramai dua kali, dapat %f" % ratio)


func test_shopping_list() -> void:
	var rng := _rng()
	var kinds := {}
	for i in 1000:
		var list := Demand.shopping_list(rng)
		kinds[list.size()] = true
		for id in list:
			if not Balance.ITEMS.has(id) or list[id] < 1 or list[id] > 2:
				check(false, "isi daftar salah: %s" % list)
				return
	check(kinds.size() == 3 and kinds.has(1) and kinds.has(3), "1 sampai 3 jenis")
