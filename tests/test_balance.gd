extends "res://tests/test_case.gd"


func test_items() -> void:
	check(Balance.ITEMS.size() == 8, "8 barang")
	check(Balance.ITEMS[&"beras"].cost == 13000, "harga beli beras")
	check(Balance.ITEMS[&"roti"].life == 3, "umur roti")
	for id in Balance.ITEMS:
		check(Balance.ITEMS[id].market > Balance.ITEMS[id].cost, "%s bisa untung" % id)
