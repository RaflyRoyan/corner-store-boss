class_name Goal
extends RefCounted
## Memilih satu tujuan berikutnya untuk pemain: pembelian yang paling cepat balik modal,
## syarat kelas yang belum terpenuhi, atau biaya naik kelas.
##
## Tujuan adalah Dictionary {kind, id, level, from}:
## kind = beli, syarat, atau kelas; id = barang atau peningkatan (kosong untuk kelas);
## level = tingkat yang dituju; from = tingkat saat tujuan dipilih, untuk batang kemajuan.
## Dictionary kosong berarti semuanya sudah maksimal.

## Tujuan lama dipertahankan kecuali yang baru lebih baik sebanyak ini.
const KEEP := 1.3
## Tingkat berikutnya dipilih daripada lonjakan harga jika hasilnya hampir sama baiknya.
const NEAR := 0.9
## Pembelian berurutan paling banyak yang dipertimbangkan untuk melonggarkan toko.
const LOOSEN_STEPS := 5


## `taps` adalah ketukan pemain per detik, `previous` tujuan yang sedang ditampilkan.
static func choose(shop: Shop, taps: float, previous := {}) -> Dictionary:
	var now := income(shop, taps)
	var best := _best_purchase(shop, taps, now)
	var pending := is_pending(shop, previous)
	if pending and previous.kind == &"beli" and best.ratio > 0.0:
		var ratio := _ratio(shop, taps, now, previous.id, previous.level)
		if previous.id == best.id or ratio * KEEP >= best.ratio:
			best = {"id": previous.id, "level": previous.level, "ratio": maxf(ratio, best.ratio if previous.id == best.id else 0.0)}
	if shop.class_cost() >= 0:
		var plan := _class_step(shop)
		var wait := maxf(0.0, plan.total - shop.money) / maxf(now, 1.0)
		var saving: bool = pending and previous.kind != &"beli"
		# Menabung untuk kelas, kecuali pembelian lain balik modal sebelum tabungannya cukup.
		if best.id == &"" or best.ratio * wait <= (KEEP if saving else 1.0):
			if saving and previous.kind == plan.kind and previous.id != &"":
				return previous
			return _make(shop, plan.kind, plan.id, plan.level)
	if best.id == &"":
		return {}
	if pending and previous.kind == &"beli" and previous.id == best.id and previous.level == best.level:
		return previous
	return _make(shop, &"beli", best.id, best.level)


## Benar selama tujuan itu belum tercapai dan masih mungkin di kelas ini.
static func is_pending(shop: Shop, goal: Dictionary) -> bool:
	if goal.is_empty():
		return false
	if goal.kind == &"kelas":
		return shop.shop_class < goal.level
	return shop.levels[goal.id] < goal.level and goal.level <= shop.max_level(goal.id)


## Biaya yang tersisa sampai tujuan tercapai, tanpa menghitung uang yang dimiliki.
static func remaining(shop: Shop, goal: Dictionary) -> int:
	if goal.kind == &"kelas":
		return maxi(0, shop.class_cost())
	return shop.cost_between(goal.id, shop.levels[goal.id], goal.level)


## Biaya yang sudah dibayar untuk tujuan ini sejak dipilih.
static func paid(shop: Shop, goal: Dictionary) -> int:
	return 0 if goal.kind == &"kelas" else shop.cost_between(goal.id, goal.from, shop.levels[goal.id])


## Perkiraan penghasilan per detik bermain dengan `taps` ketukan per detik, termasuk Mode Ramai.
static func income(shop: Shop, taps: float) -> float:
	var arrivals := taps * _value(shop, &"promosi") + _value(shop, &"karyawan")
	var limit := minf(shop.till_speed(), shop.space_speed())
	var flow := minf(arrivals, limit)
	if flow <= 0.0:
		return 0.0
	var fill: float = Balance.CLASSES[shop.shop_class].rush / flow
	var rush := _value(shop, &"pesta")
	var busy := Balance.RUSH_SALE * minf(arrivals * Balance.RUSH_ARRIVALS / 100.0, limit)
	return shop.average_amount() * (fill * flow + rush * busy) / (fill + rush)


## Peningkatan yang melonggarkan batas arus pembeli saat ini, termurah per tambahan pembeli.
static func loosen(shop: Shop, taps: float) -> StringName:
	var arrivals := taps * _value(shop, &"promosi") + _value(shop, &"karyawan")
	var limits := [[arrivals, [&"promosi", &"karyawan"]], [shop.till_speed(), [&"kasir", &"meja"]],
			[shop.space_speed(), [&"perluasan"]]]
	limits.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var best := &""
	var best_ratio := 0.0
	for id: StringName in limits[0][1]:
		var price := shop.cost(id)
		if price < 0:
			continue
		var gain: float = taps * Balance.UPGRADES[id].step if id == &"promosi" else float(Balance.UPGRADES[id].step)
		if id == &"kasir":
			gain *= shop.tills()
		elif id == &"meja":
			gain = _value(shop, &"kasir")
		if gain / price > best_ratio:
			best_ratio = gain / price
			best = id
	return best


## Pembelian dengan tambahan penghasilan terbesar per rupiah: {id, level, ratio}.
## Untuk barang juga dihitung menuju lonjakan harga berikutnya.
static func _best_purchase(shop: Shop, taps: float, now: float) -> Dictionary:
	var best := {"id": &"", "level": 0, "ratio": 0.0}
	for id: StringName in shop.levels:
		if shop.cost(id) < 0:
			continue
		var level: int = shop.levels[id] + 1
		var ratio := _ratio(shop, taps, now, id, level)
		var jump := _next_jump(shop, id)
		if jump > level:
			var jump_ratio := _ratio(shop, taps, now, id, jump)
			if ratio < jump_ratio * NEAR:
				ratio = jump_ratio
				level = jump
		if ratio > best.ratio:
			best = {"id": id, "level": level, "ratio": ratio}
	# Kadang satu pembelian baru berguna bersama pembelian berikutnya, misalnya
	# kasir lalu perluasan. Yang ditunjuk adalah langkah pertamanya.
	var saved := shop.levels.duplicate()
	var first := &""
	var total := 0
	for i in LOOSEN_STEPS:
		var id := loosen(shop, taps)
		if id == &"":
			break
		if first == &"":
			first = id
		total += shop.cost(id)
		shop.levels[id] += 1
		var ratio := (income(shop, taps) - now) / total
		if ratio > best.ratio * 1.0001:
			best = {"id": first, "level": saved[first] + 1, "ratio": ratio}
	shop.levels.assign(saved)
	return best


## Tambahan penghasilan per rupiah jika `id` dinaikkan sampai `level`.
static func _ratio(shop: Shop, taps: float, now: float, id: StringName, level: int) -> float:
	var saved: int = shop.levels[id]
	var price := shop.cost_between(id, saved, level)
	shop.levels[id] = level
	var gain := income(shop, taps) - now
	shop.levels[id] = saved
	return gain / maxi(1, price)


## Tingkat berikutnya yang melipatgandakan harga barang, atau 0.
static func _next_jump(shop: Shop, id: StringName) -> int:
	if Balance.GOODS.has(id):
		for milestone in Balance.MILESTONES:
			if milestone > shop.levels[id]:
				return milestone if milestone <= shop.max_level(id) else 0
	return 0


## Langkah menuju kelas berikutnya dan biaya seluruhnya: {kind, id, level, total}.
## Syarat termurah lebih dulu, supaya selalu ada kemajuan.
static func _class_step(shop: Shop) -> Dictionary:
	var step := {"kind": &"kelas", "id": &"", "level": shop.shop_class + 1, "total": shop.class_cost()}
	var cheapest := -1
	for need in shop.class_requirements():
		if need.have >= need.needed:
			continue
		var price := shop.cost_between(need.id, need.have, need.needed)
		step.total += price
		if cheapest < 0 or price < cheapest:
			cheapest = price
			step.kind = &"syarat"
			step.id = need.id
			step.level = need.needed
	return step


static func _make(shop: Shop, kind: StringName, id: StringName, level: int) -> Dictionary:
	return {"kind": kind, "id": id, "level": level, "from": shop.levels.get(id, 0)}


static func _value(shop: Shop, id: StringName) -> float:
	return shop.effect(id, shop.levels[id])
