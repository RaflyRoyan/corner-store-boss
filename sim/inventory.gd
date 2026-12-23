class_name Inventory
extends RefCounted
## Stok di gudang dan rak, dicatat per kelompok pembelian {qty, unit_cost, day}.
## Kelompok selalu terurut dari yang tertua.

var _warehouse := {}
var _shelf := {}
var _allocation := {}


func _init() -> void:
	for id in Balance.ITEMS:
		_warehouse[id] = []
		_shelf[id] = []
		_allocation[id] = Balance.START_ALLOCATION


func add(id: StringName, qty: int, unit_cost: int, day: int) -> void:
	_insert(_warehouse[id], {"qty": qty, "unit_cost": unit_cost, "day": day})


func warehouse(id: StringName) -> int:
	return _count(_warehouse[id])


func shelf(id: StringName) -> int:
	return _count(_shelf[id])


func total(id: StringName) -> int:
	return warehouse(id) + shelf(id)


func is_empty() -> bool:
	for id in Balance.ITEMS:
		if total(id) > 0:
			return false
	return true


func allocation(id: StringName) -> int:
	return _allocation[id]


func allocated() -> int:
	var sum := 0
	for id in _allocation:
		sum += _allocation[id]
	return sum


func set_allocation(id: StringName, qty: int, capacity: int) -> bool:
	if qty < 0 or allocated() - allocation(id) + qty > capacity:
		return false
	_allocation[id] = qty
	var excess := shelf(id) - qty
	while excess > 0:
		var newest: Dictionary = _shelf[id].back()
		var moved := mini(excess, newest.qty)
		_insert(_warehouse[id], {"qty": moved, "unit_cost": newest.unit_cost, "day": newest.day})
		newest.qty -= moved
		if newest.qty == 0:
			_shelf[id].pop_back()
		excess -= moved
	return true


## Memindahkan barang dari gudang ke rak. Mengembalikan jumlah yang pindah.
func restock(id: StringName, max_qty: int) -> int:
	var moved := 0
	for lot in _remove(_warehouse[id], mini(max_qty, allocation(id) - shelf(id))):
		_insert(_shelf[id], lot)
		moved += lot.qty
	return moved


## Mengambil barang tertua dari rak.
func take(id: StringName, qty: int) -> Array:
	return _remove(_shelf[id], qty)


func put_back(id: StringName, lots: Array) -> void:
	for lot in lots:
		_insert(_shelf[id], lot)


## Membuang barang yang masa jualnya berakhir pada malam `day`.
func expire(day: int) -> Dictionary:
	var gone := {}
	for id in Balance.ITEMS:
		var life: int = Balance.ITEMS[id].life
		if life == 0:
			continue
		for place in [_warehouse, _shelf]:
			while not place[id].is_empty() and place[id][0].day + life - 1 <= day:
				var lot: Dictionary = place[id].pop_front()
				var entry: Dictionary = gone.get_or_add(id, {"qty": 0, "cost": 0})
				entry.qty += lot.qty
				entry.cost += lot.qty * lot.unit_cost
	return gone


func _count(lots: Array) -> int:
	var sum := 0
	for lot in lots:
		sum += lot.qty
	return sum


func _insert(lots: Array, lot: Dictionary) -> void:
	var at := 0
	while at < lots.size() and lots[at].day <= lot.day:
		if lots[at].day == lot.day and lots[at].unit_cost == lot.unit_cost:
			lots[at].qty += lot.qty
			return
		at += 1
	lots.insert(at, lot.duplicate())


func _remove(lots: Array, qty: int) -> Array:
	var removed := []
	while qty > 0 and not lots.is_empty():
		var part := mini(qty, lots[0].qty)
		removed.append({"qty": part, "unit_cost": lots[0].unit_cost, "day": lots[0].day})
		lots[0].qty -= part
		if lots[0].qty == 0:
			lots.pop_front()
		qty -= part
	return removed
