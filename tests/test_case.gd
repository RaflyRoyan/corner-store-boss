extends RefCounted
## Kelas dasar semua test. Penguji mengisi `tree` sebelum menjalankan test.

var tree: SceneTree
var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


## Mengisi toko sampai penuh lewat ketukan, tanpa mengubah tingkatnya.
func fill_shop(shop: Shop) -> void:
	var before := shop.levels.duplicate()
	shop.levels[&"promosi"] = 26
	shop.levels[&"kasir"] = 0
	for i in 200:
		if shop.is_full():
			break
		shop.tap()
		shop.step()
	shop.levels = before
	check(shop.is_full(), "toko uji harus penuh")


## Melayani pembeli sampai Mode Ramai siap.
func fill_rush(shop: Shop) -> void:
	for i in 20000:
		if shop.rush_meter >= 1.0:
			break
		shop.tap()
		shop.step()
	check(shop.rush_meter >= 1.0, "Mode Ramai harus siap")


func give_money(shop: Shop, amount: int) -> void:
	shop.money = amount
	shop.lifetime = maxi(shop.lifetime, amount)


## Memenuhi syarat dan biaya kelas berikutnya.
func ready_for_class(shop: Shop) -> void:
	for need: Dictionary in shop.class_requirements():
		shop.levels[need.id] = need.needed
	give_money(shop, shop.class_cost())
