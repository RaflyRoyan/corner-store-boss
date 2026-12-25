extends "res://tests/test_case.gd"
## Tujuan berikutnya: pilihan, biaya, kestabilan, dan tempo pemain yang hanya menurutinya.

const Players := preload("res://tests/players.gd")


func test_choice_does_not_change_the_shop() -> void:
	var player = Players.create({"policy": &"untung"})
	for i in 20:
		player.play(30)
		var before: Dictionary = player.shop.to_dict()
		Goal.choose(player.shop, 4.0)
		check(player.shop.to_dict() == before, "memilih tujuan tidak boleh mengubah toko")


func test_first_goal_is_small_and_possible() -> void:
	var shop := Shop.start(1)
	var goal := Goal.choose(shop, 4.0)
	check(goal.kind == &"beli" and Goal.is_pending(shop, goal), "tujuan pertama: %s" % goal)
	check(Goal.remaining(shop, goal) <= 200000, "tujuan pertama harus dekat: %d" % Goal.remaining(shop, goal))


func test_milestones_are_counted() -> void:
	var shop := Shop.start(1)
	for id: StringName in Balance.UPGRADES:
		shop.levels[id] = shop.max_level(id)
	shop.shop_class = 3
	shop.levels.merge({&"beras": 25, &"mi": 8, &"telur": 25, &"air": 25, &"roti": 25, &"sabun": 25, &"susu": 25, &"minyak": 25}, true)
	var goal := Goal.choose(shop, 4.0)
	check(goal.id == &"mi" and goal.level == 10, "harus menuju lonjakan harga: %s" % goal)
	var price := shop.cost(&"mi")
	shop.levels[&"mi"] = 9
	price += shop.cost(&"mi")
	check(Goal.paid(shop, goal) + Goal.remaining(shop, goal) == price, "biaya terbayar dan tersisa")


func test_class_goals() -> void:
	var shop := Shop.start(1)
	for id: StringName in shop.levels:
		shop.levels[id] = shop.max_level(id)
	shop.levels[&"air"] = 19
	var goal := Goal.choose(shop, 4.0)
	check(goal.id == &"air" and goal.level >= 20, "syarat yang kurang: %s" % goal)
	shop.levels[&"air"] = shop.max_level(&"air")
	goal = Goal.choose(shop, 4.0, goal)
	check(goal.kind == &"kelas" and Goal.remaining(shop, goal) == shop.class_cost(), "biaya kelas: %s" % goal)
	give_money(shop, shop.class_cost())
	shop.upgrade_class()
	check(not Goal.is_pending(shop, goal), "tujuan selesai setelah naik kelas")
	shop.shop_class = 3
	for id: StringName in shop.levels:
		shop.levels[id] = shop.max_level(id)
	check(Goal.choose(shop, 4.0, goal).is_empty(), "semuanya maksimal")


func test_goal_survives_no_taps() -> void:
	check(not Goal.choose(Shop.start(1), 0.0).is_empty(), "tanpa ketukan tetap ada tujuan")


## Sasaran pemilik: hanya menuruti tujuan, 4 ketukan per detik.
func test_following_only_the_goal_is_a_good_plan() -> void:
	for game_seed in [1, 2]:
		var player = Players.create({"policy": &"tujuan", "stop_class": 2}, game_seed)
		player.play(3600)
		check(player.class_times.size() == 2, "harus mencapai Minimarket")
		if player.class_times.size() == 2:
			check(player.class_times[0] <= 12 * 60, "Toko Kelontong %.1f menit" % (player.class_times[0] / 60))
			check(player.class_times[1] <= 50 * 60, "Minimarket %.1f menit" % (player.class_times[1] / 60))
		check(player.goal_changes <= 5, "tujuan berganti sendiri %d kali" % player.goal_changes)
		check(player.longest_gap(600) <= 40, "jeda terlama %.1f detik" % player.longest_gap(600))


func test_choice_is_cheap() -> void:
	var player = Players.create({"policy": &"untung"})
	player.play(1200)
	var began := Time.get_ticks_usec()
	for i in 50:
		Goal.choose(player.shop, 4.0, player.goal)
	var each := (Time.get_ticks_usec() - began) / 50.0
	check(each < 5000.0, "satu pilihan memakan %.0f mikrodetik" % each)
