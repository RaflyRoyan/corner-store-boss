class_name Demand
extends RefCounted
## Rumus jumlah pembeli, waktu datang, isi belanja, dan reaksi terhadap harga.


static func buy_chance(price: int, market: int) -> float:
	var markup := float(price) / market - 1.0
	return clampf(Balance.BUY_CHANCE_BASE - Balance.BUY_CHANCE_SLOPE * markup, 0.0, 1.0)


static func customer_count(reputation: float, event_id: StringName) -> int:
	var factor := Balance.REPUTATION_BASE_FACTOR + Balance.REPUTATION_FACTOR * reputation
	if event_id != &"":
		factor *= Balance.EVENTS[event_id].customers
	return roundi(Balance.BASE_CUSTOMERS * factor)


static func arrival_minutes(count: int, rng: RandomNumberGenerator) -> Array[int]:
	var slots: Array[int] = []
	for minute in Balance.DAY_MINUTES:
		slots.append(minute)
		for rush in Balance.RUSH_HOURS:
			if minute >= rush[0] and minute < rush[1]:
				for i in Balance.RUSH_WEIGHT - 1:
					slots.append(minute)
	var minutes: Array[int] = []
	for i in count:
		minutes.append(slots[rng.randi_range(0, slots.size() - 1)])
	minutes.sort()
	return minutes


static func shopping_list(rng: RandomNumberGenerator) -> Dictionary:
	var list := {}
	for i in rng.randi_range(1, Balance.MAX_KINDS):
		var weight_left := 0
		for id in Balance.ITEMS:
			if not list.has(id):
				weight_left += Balance.ITEMS[id].weight
		var roll := rng.randi_range(1, weight_left)
		for id in Balance.ITEMS:
			if list.has(id):
				continue
			roll -= Balance.ITEMS[id].weight
			if roll <= 0:
				list[id] = rng.randi_range(1, Balance.MAX_UNITS)
				break
	return list
