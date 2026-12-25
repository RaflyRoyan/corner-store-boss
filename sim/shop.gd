class_name Shop
extends RefCounted
## Seluruh keadaan dan aturan toko. Maju dengan step(), 0,1 detik setiap langkah.

## Pecahan pembeli dihitung dalam satuan bulat supaya jumlahnya tepat.
## Nilai peningkatan dikali 1000, dan kedatangan dikali persentase Mode Ramai.
const TAP_UNIT := 1000 * 100
const AUTO_UNIT := TAP_UNIT * Balance.TICKS_PER_SECOND
const WORK_UNIT := 1000 * Balance.TICKS_PER_SECOND
## Angka bulat terbesar yang masih tepat di JSON.
const MAX_WHOLE := 9007199254740991

var money := 0
## Seluruh uang yang pernah diterima.
var lifetime := 0
var shop_class := 0
## Tingkat semua barang dan peningkatan. Barang bertingkat 0 belum dibuka.
var levels := {}
## Pembeli di dalam toko, urut kedatangan: {id, items, amount, till, progress, ready}.
## ready adalah langkah saat pembeli selesai memilih barang. Yang sedang dilayani
## selalu berada di depan, karena semua orang dilayani menurut urutan.
var customers: Array[Dictionary] = []
var rush_meter: float:
	get:
		return float(_rush_count) / _rush_need()
var rush_left: float:
	get:
		return float(_rush_ticks) / Balance.TICKS_PER_SECOND

var _rng := RandomNumberGenerator.new()
var _tick := 0
var _next_customer := 1
var _rush_count := 0
var _rush_ticks := 0
## Pecahan pembeli yang belum datang.
var _tap_units := 0
var _auto_units := 0
## Kemajuan layanan setiap kasir.
var _work: Array[int] = []
## Ketukan yang berhasil pada setiap langkah dalam satu detik terakhir.
var _taps: Array[int] = []
var _events: Array[Dictionary] = []
## Penghasilan setiap langkah terakhir, hanya untuk tampilan sehingga tidak disimpan.
var _income: Array[int] = []


func _init() -> void:
	for id in Balance.GOODS:
		levels[id] = 1 if Balance.GOODS[id].unlock == 0 else 0
	for id in Balance.UPGRADES:
		levels[id] = 0
	_work.resize(1 + Balance.UPGRADES[&"meja"].max.back())
	_taps.resize(Balance.TICKS_PER_SECOND)
	_income.resize(Balance.INCOME_TICKS)


static func start(game_seed: int) -> Shop:
	var shop := Shop.new()
	shop._rng.seed = game_seed
	return shop


func step() -> void:
	_tick += 1
	_taps[_tick % _taps.size()] = 0
	_income[_tick % _income.size()] = 0
	_auto_units += _permille(&"karyawan") * _arrival_percent()
	@warning_ignore("integer_division")
	var arriving := _auto_units / AUTO_UNIT
	_auto_units %= AUTO_UNIT
	_arrive(arriving, &"auto")
	_serve()
	if _rush_ticks > 0:
		_rush_ticks -= 1
		if _rush_ticks == 0:
			_emit({"type": &"rush_end"})


## Mengembalikan jumlah pembeli yang datang. Ketukan yang ditolak tidak memakai jatah.
func tap() -> int:
	if is_full() or _taps_used() >= Balance.MAX_TAPS_PER_SECOND:
		return 0
	_taps[_tick % _taps.size()] += 1
	_tap_units += _permille(&"promosi") * _arrival_percent()
	@warning_ignore("integer_division")
	var arriving := _tap_units / TAP_UNIT
	_tap_units %= TAP_UNIT
	return _arrive(arriving, &"tap")


func is_full() -> bool:
	return customers.size() >= capacity()


func capacity() -> int:
	return roundi(effect(&"perluasan", levels[&"perluasan"]))


func tills() -> int:
	return roundi(effect(&"meja", levels[&"meja"]))


## Yang paling membatasi toko saat ini: promosi (kurang pembeli), kasir, atau perluasan.
func bottleneck() -> StringName:
	if not is_full():
		return &"promosi"
	return &"kasir" if till_speed() <= space_speed() else &"perluasan"


## Biaya tingkat berikutnya, atau -1 jika sudah maksimal untuk kelas ini.
func cost(id: StringName) -> int:
	return cost_between(id, levels[id], levels[id] + 1) if levels.has(id) and levels[id] < max_level(id) else -1


## Biaya seluruh tingkat dari `from` sampai `to`, tanpa memeriksa batas kelas.
func cost_between(id: StringName, from: int, to: int) -> int:
	var total := 0
	for level in range(from, to):
		total += _cost_at(id, level)
	return total


func _cost_at(id: StringName, level: int) -> int:
	if Balance.GOODS.has(id):
		var good: Dictionary = Balance.GOODS[id]
		return good.unlock if level == 0 else _tidy(good.cost * level * pow(Balance.GOODS_GROWTH, level - 1))
	var upgrade: Dictionary = Balance.UPGRADES[id]
	return _tidy(upgrade.cost * pow(upgrade.growth, level))


func can_buy(id: StringName) -> bool:
	var price := cost(id)
	return price >= 0 and money >= price


func buy(id: StringName) -> bool:
	if not can_buy(id):
		return false
	money -= cost(id)
	levels[id] += 1
	return true


func is_unlocked(id: StringName) -> bool:
	return Balance.UPGRADES.has(id) or levels.get(id, 0) > 0


func max_level(id: StringName) -> int:
	return _max_level(id, shop_class)


## Nilai pada suatu tingkat: harga jual untuk barang, selain itu menurut unit di Balance.
func effect(id: StringName, level: int) -> float:
	if Balance.GOODS.has(id):
		return float(_price(id, level))
	if not Balance.UPGRADES.has(id):
		return 0.0
	var upgrade: Dictionary = Balance.UPGRADES[id]
	return upgrade.base + upgrade.step * level


func item_price(id: StringName) -> int:
	return _price(id, levels.get(id, 0))


## Biaya naik kelas, atau -1 di kelas tertinggi.
func class_cost() -> int:
	return -1 if shop_class + 1 >= Balance.CLASSES.size() else int(Balance.CLASSES[shop_class + 1].cost)


func class_requirements() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if class_cost() < 0:
		return list
	var needs: Dictionary = Balance.CLASSES[shop_class + 1].needs
	for id: StringName in needs:
		list.append({"id": id, "needed": needs[id], "have": levels[id]})
	return list


func can_upgrade_class() -> bool:
	return class_cost() >= 0 and money >= class_cost() \
			and class_requirements().all(func(need: Dictionary) -> bool: return need.have >= need.needed)


func upgrade_class() -> bool:
	if not can_upgrade_class():
		return false
	money -= class_cost()
	var old_need := _rush_need()
	shop_class += 1
	# Meteran tetap terisi sebanyak bagian yang sama.
	@warning_ignore("integer_division")
	var kept := _rush_count * _rush_need() / old_need
	_rush_count = kept
	_emit({"type": &"class_up"})
	return true


func start_rush() -> bool:
	if _rush_count < _rush_need():
		return false
	_rush_count = 0
	_rush_ticks = roundi(effect(&"pesta", levels[&"pesta"]) * Balance.TICKS_PER_SECOND)
	_emit({"type": &"rush_start"})
	return true


## Penghasilan nyata rata-rata selama INCOME_TICKS terakhir.
func income_per_second() -> float:
	var total := 0.0
	for amount in _income:
		total += amount
	return total * Balance.TICKS_PER_SECOND / _income.size()


## Perkiraan tanpa ketukan dan tanpa Mode Ramai.
func auto_income_per_second() -> float:
	var speed := minf(effect(&"karyawan", levels[&"karyawan"]), minf(till_speed(), space_speed()))
	return speed * average_amount()


## Rata-rata belanja satu pembeli dengan tingkat sekarang.
func average_amount() -> float:
	var total := 0.0
	var fallback := 0.0
	var chances := 0.0
	var nothing := 1.0
	var basket := effect(&"keranjang", levels[&"keranjang"])
	for id: StringName in Balance.GOODS:
		if levels[id] == 0:
			continue
		var chance: float = Balance.GOODS[id].chance
		total += chance * basket * item_price(id)
		fallback += chance * item_price(id)
		chances += chance
		nothing *= maxf(0.0, 1.0 - chance * basket)
	return total + nothing * fallback / chances


func offline_income(seconds: int) -> int:
	var time := clampi(seconds, 0, Balance.OFFLINE_MAX_SECONDS)
	return int(auto_income_per_second() * effect(&"penjaga", levels[&"penjaga"]) * time)


## Mengembalikan jumlah yang dihitung dan menambahkannya ke uang.
func collect_offline(seconds: int) -> int:
	var amount := offline_income(seconds)
	_receive(amount)
	return amount


func take_events() -> Array[Dictionary]:
	var taken := _events
	_events = []
	return taken


## Memasukkan pembeli sebanyak yang muat.
func _arrive(count: int, source: StringName) -> int:
	var fitting := clampi(count, 0, capacity() - customers.size())
	for i in fitting:
		var items := _pick_items()
		var amount := 0
		for id: StringName in items:
			amount += items[id] * item_price(id)
		customers.append({"id": _next_customer, "items": items, "amount": amount, "till": -1,
				"progress": 0.0, "ready": _tick + Balance.BROWSE_TICKS})
		_emit({"type": &"arrive", "customer": _next_customer, "items": items.duplicate(), "source": source})
		_next_customer += 1
	return fitting


## Setiap barang terbuka diambil sebanyak rata-ratanya. Tidak ada yang pergi dengan tangan kosong.
func _pick_items() -> Dictionary:
	var items := {}
	var basket := effect(&"keranjang", levels[&"keranjang"])
	var chances := 0.0
	for id: StringName in Balance.GOODS:
		if levels[id] == 0:
			continue
		var wanted: float = Balance.GOODS[id].chance * basket
		var count := int(wanted) + (1 if _rng.randf() < fmod(wanted, 1.0) else 0)
		if count > 0:
			items[id] = count
		chances += Balance.GOODS[id].chance
	if items.is_empty():
		var draw := _rng.randf() * chances
		for id: StringName in Balance.GOODS:
			if levels[id] == 0:
				continue
			items = {id: 1}
			draw -= Balance.GOODS[id].chance
			if draw < 0.0:
				break
	return items


func _serve() -> void:
	var speed := _permille(&"kasir")
	for till in tills():
		var current := _customer_at(till)
		if current < 0:
			current = _call_next(till)
		if current < 0:
			continue
		_work[till] += speed
		# Sisa kerja berlanjut ke pembeli berikutnya, supaya kecepatan tidak dibulatkan.
		while current >= 0 and _work[till] >= WORK_UNIT:
			_work[till] -= WORK_UNIT
			_sell(current)
			current = _call_next(till)
		if current < 0:
			_work[till] = 0
		else:
			customers[current].progress = float(_work[till]) / WORK_UNIT


func _customer_at(till: int) -> int:
	for i in mini(customers.size(), _work.size()):
		if customers[i].till == till:
			return i
	return -1


## Pembeli terdepan yang siap mengisi kasir ini. Mengembalikan urutannya, atau -1.
func _call_next(till: int) -> int:
	for i in mini(customers.size(), _work.size()):
		if customers[i].till < 0:
			if customers[i].ready > _tick:
				return -1
			customers[i].till = till
			_emit({"type": &"serve", "customer": customers[i].id, "till": till})
			return i
	return -1


func _sell(index: int) -> void:
	var customer := customers[index]
	customers.remove_at(index)
	var rush := _rush_ticks > 0
	var amount: int = customer.amount * (Balance.RUSH_SALE if rush else 1)
	_receive(amount)
	_income[_tick % _income.size()] += amount
	_emit({"type": &"sale", "customer": customer.id, "till": customer.till, "amount": amount, "rush": rush})
	if not rush and _rush_count < _rush_need():
		_rush_count += 1
		if _rush_count == _rush_need():
			_emit({"type": &"rush_ready"})


func _receive(amount: int) -> void:
	money = mini(money + amount, Balance.MAX_MONEY)
	lifetime = mini(lifetime + amount, Balance.MAX_MONEY)


func _emit(event: Dictionary) -> void:
	_events.append(event)
	if _events.size() > Balance.MAX_EVENTS:
		_events.pop_front()


func _taps_used() -> int:
	var used := 0
	for count in _taps:
		used += count
	return used


func _arrival_percent() -> int:
	return Balance.RUSH_ARRIVALS if _rush_ticks > 0 else 100


func _rush_need() -> int:
	return Balance.CLASSES[shop_class].rush


## Pembeli per detik yang sanggup dilayani semua kasir.
func till_speed() -> float:
	return effect(&"kasir", levels[&"kasir"]) * tills()


## Pembeli per detik yang muat di toko, karena setiap orang butuh waktu memilih dan dilayani.
func space_speed() -> float:
	return capacity() / (float(Balance.BROWSE_TICKS) / Balance.TICKS_PER_SECOND
			+ 1.0 / effect(&"kasir", levels[&"kasir"]))


func _permille(id: StringName) -> int:
	return roundi(effect(id, levels[id]) * 1000.0)


func _price(id: StringName, level: int) -> int:
	return _base_price(id, level) * int(Balance.CLASSES[shop_class].income)


static func _base_price(id: StringName, level: int) -> int:
	if level < 1:
		return 0
	var good: Dictionary = Balance.GOODS[id]
	var price: int = good.price + good.step * (level - 1)
	for milestone in Balance.MILESTONES:
		if level >= milestone:
			price *= 2
	return price


static func _max_level(id: StringName, in_class: int) -> int:
	if Balance.GOODS.has(id):
		return Balance.GOODS_MAX[in_class]
	return Balance.UPGRADES[id].max[in_class] if Balance.UPGRADES.has(id) else 0


## Dibulatkan ke tiga angka pertama supaya biaya enak dibaca.
static func _tidy(value: float) -> int:
	var unit := 1
	while value / unit >= 1000.0:
		unit *= 10
	return roundi(value / unit) * unit


func to_dict() -> Dictionary:
	var people := []
	for customer in customers:
		people.append({"id": customer.id, "items": _with_text(customer.items), "amount": customer.amount,
				"till": customer.till, "ready": customer.ready})
	return {
		# Teks, karena angka JSON kehilangan ketelitian 64-bit.
		"money": str(money),
		"lifetime": str(lifetime),
		"shop_class": shop_class,
		"levels": _with_text(levels),
		"customers": people,
		"next_customer": _next_customer,
		"tick": _tick,
		"rush_count": _rush_count,
		"rush_ticks": _rush_ticks,
		"tap_units": _tap_units,
		"auto_units": _auto_units,
		"work": _work.duplicate(),
		"taps": _taps.duplicate(),
		"rng_seed": str(_rng.seed),
		"rng_state": str(_rng.state),
	}


## Mengembalikan null jika ada data yang hilang, salah tipe, atau tidak mungkin.
static func from_dict(d: Dictionary) -> Shop:
	for key: String in ["money", "lifetime", "rng_seed", "rng_state"]:
		if not _is_int64(d.get(key)):
			return null
	var shop := Shop.new()
	shop.money = d.money.to_int()
	shop.lifetime = d.lifetime.to_int()
	if shop.money < 0 or shop.money > shop.lifetime or shop.lifetime > Balance.MAX_MONEY:
		return null
	var saved_class: Variant = whole(d.get("shop_class"), 0, Balance.CLASSES.size() - 1)
	if saved_class == null or not _has_exact_keys(d.get("levels"), shop.levels):
		return null
	shop.shop_class = saved_class
	for id: StringName in shop.levels:
		# Barang awal tidak mungkin tertutup lagi.
		var level: Variant = whole(d.levels[id], shop.levels[id], shop.max_level(id))
		if level == null:
			return null
		shop.levels[id] = level
	# Syarat kelas yang sudah dilewati pasti masih terpenuhi, karena tingkat tidak pernah turun.
	for passed in shop.shop_class + 1:
		var needs: Dictionary = Balance.CLASSES[passed].needs
		for id: StringName in needs:
			if shop.levels[id] < needs[id]:
				return null

	var longest := roundi(shop.effect(&"pesta", shop.levels[&"pesta"]) * Balance.TICKS_PER_SECOND)
	var limits := {"tick": MAX_WHOLE, "next_customer": MAX_WHOLE, "rush_count": shop._rush_need(),
			"rush_ticks": longest, "tap_units": TAP_UNIT - 1, "auto_units": AUTO_UNIT - 1}
	for key: String in limits:
		var value: Variant = whole(d.get(key), 1 if key == "next_customer" else 0, limits[key])
		if value == null:
			return null
		shop.set("_" + key, value)
	# Meteran tidak terisi selama Mode Ramai.
	if shop._rush_ticks > 0 and shop._rush_count > 0:
		return null
	if not _read_counts(shop._taps, d.get("taps"), Balance.MAX_TAPS_PER_SECOND) \
			or shop._taps_used() > Balance.MAX_TAPS_PER_SECOND \
			or not _read_counts(shop._work, d.get("work"), WORK_UNIT - 1) \
			or not shop._read_customers(d.get("customers")):
		return null

	# Seed harus lebih dulu, karena mengisi seed mengatur ulang state.
	shop._rng.seed = d.rng_seed.to_int()
	shop._rng.state = d.rng_state.to_int()
	return shop


func _read_customers(saved: Variant) -> bool:
	if not saved is Array or saved.size() > capacity():
		return false
	var busy := {}
	var previous := {"id": 0, "ready": 0, "till": 0}
	for entry: Variant in saved:
		if not entry is Dictionary or not entry.get("items") is Dictionary or entry.items.is_empty():
			return false
		var id: Variant = whole(entry.get("id"), previous.id + 1, _next_customer - 1)
		var ready: Variant = whole(entry.get("ready"), previous.ready, _tick + Balance.BROWSE_TICKS)
		var till: Variant = whole(entry.get("till"), -1, tills() - 1)
		if id == null or ready == null or till == null:
			return false
		if till >= 0:
			# Yang dilayani selalu di depan, satu orang per kasir, dan sudah selesai memilih.
			if busy.has(till) or previous.till < 0 or ready > _tick:
				return false
			busy[till] = true
		var items := {}
		var most := 0
		var least := 0
		for key: Variant in entry.items:
			if not (key is String or key is StringName) or not Balance.GOODS.has(StringName(key)) \
					or levels[StringName(key)] == 0:
				return false
			var good := StringName(key)
			var limit := ceili(Balance.GOODS[good].chance * effect(&"keranjang", levels[&"keranjang"]))
			var count: Variant = whole(entry.items[key], 1, limit)
			if count == null:
				return false
			items[good] = count
			most += count * item_price(good)
			least += count * _base_price(good, 1)
		# Harga hanya bisa naik sejak pembeli datang.
		var amount: Variant = whole(entry.get("amount"), least, most)
		if amount == null:
			return false
		customers.append({"id": id, "items": items, "amount": amount, "till": till,
				"progress": float(_work[till]) / WORK_UNIT if till >= 0 else 0.0, "ready": ready})
		previous = customers.back()
	for till in _work.size():
		if _work[till] > 0 and not busy.has(till):
			return false
	return true


static func _read_counts(into: Array[int], saved: Variant, limit: int) -> bool:
	if not saved is Array or saved.size() != into.size():
		return false
	for i in into.size():
		var value: Variant = whole(saved[i], 0, limit)
		if value == null:
			return false
		into[i] = value
	return true


## JSON menjadikan semua angka float. Mengembalikan int, atau null jika bukan
## bilangan bulat di dalam batas.
static func whole(value: Variant, minimum: int, maximum: int) -> Variant:
	if not (value is int or value is float):
		return null
	if not (value >= minimum and value <= mini(maximum, MAX_WHOLE)) or value != floor(value):
		return null
	return int(value)


## Benar jika `value` adalah Dictionary dengan kunci yang persis sama dengan `table`.
static func _has_exact_keys(value: Variant, table: Dictionary) -> bool:
	return value is Dictionary and value.size() == table.size() and value.has_all(table.keys())


## Salinan dengan kunci StringName menjadi String, seperti hasil JSON.
static func _with_text(source: Dictionary) -> Dictionary:
	var result := {}
	for key in source:
		result[String(key)] = source[key]
	return result


static func _is_int64(value: Variant) -> bool:
	if not value is String or not value.is_valid_int():
		return false
	var digits: String = value.trim_prefix("-")
	var limit := "9223372036854775808" if value.begins_with("-") else "9223372036854775807"
	# Batas diperiksa sebagai teks, karena to_int() mencetak error jika melebihi 64-bit.
	return digits.length() < limit.length() or (digits.length() == limit.length() and digits <= limit)
