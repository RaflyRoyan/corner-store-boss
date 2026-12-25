extends RefCounted
## Pemain otomatis yang memakai aturan asli, untuk mengukur tempo permainan.

const TICKS := Balance.TICKS_PER_SECOND

## Pilihan pemain:
## taps = ketukan per detik; policy = murah, untung, cermat, atau tujuan;
## session dan away = lama bermain dan lama aplikasi ditutup dalam detik (0 = tanpa jeda);
## quit_taps = berhenti mengetuk setelah karyawan pertama;
## stop_class = berhenti saat mencapai kelas ini.
var shop: Shop
var taps := 4.0
var policy := &"untung"
var session := 0
var away := 0
var quit_taps := false
var stop_class := 99

## Detik bermain aktif.
var time := 0.0
## {id, time, level, wait, chosen}; chosen salah jika dibeli hanya untuk syarat kelas.
## Kelas dicatat dengan id &"kelas".
var bought: Array[Dictionary] = []
var class_times: Array[float] = []
## Detik toko penuh dan detik bermain di setiap kelas.
var full_time: Array[float] = [0.0, 0.0, 0.0, 0.0]
var class_time: Array[float] = [0.0, 0.0, 0.0, 0.0]
## Penghasilan luring dan jumlah jeda.
var offline_total := 0
var first_rush := -1.0

## Tujuan yang ditampilkan permainan, diperbarui setiap detik. Hanya untuk policy tujuan.
var goal := {}
## Berapa kali tujuan berganti tanpa ada pembelian.
var goal_changes := 0

var _target := &""
var _forced := false
var _tap_sum := 0.0
var _until_away := 0


static func create(options: Dictionary, game_seed := 1) -> RefCounted:
	var player = new()
	for key: String in options:
		player.set(key, options[key])
	player.shop = Shop.start(game_seed)
	player._until_away = player.session * TICKS
	return player


func play(seconds: float) -> void:
	for i in roundi(seconds * TICKS):
		if shop.shop_class >= stop_class:
			return
		_step()


func _step() -> void:
	if not (quit_taps and shop.levels[&"karyawan"] > 0):
		_tap_sum += taps / TICKS
		while _tap_sum >= 1.0:
			_tap_sum -= 1.0
			shop.tap()
	shop.step()
	time += 1.0 / TICKS
	class_time[shop.shop_class] += 1.0 / TICKS
	full_time[shop.shop_class] += 1.0 / TICKS if shop.is_full() else 0.0
	if shop.rush_meter >= 1.0 and shop.start_rush() and first_rush < 0.0:
		first_rush = time
	if session > 0:
		_until_away -= 1
		if _until_away <= 0:
			_until_away = session * TICKS
			offline_total += shop.collect_offline(away)
	if policy == &"tujuan":
		_follow_goal()
	else:
		_spend()


## Hanya membeli yang ditunjuk tujuan, seperti pemain yang selalu menurut.
func _follow_goal() -> void:
	if roundi(time * TICKS) % TICKS == 0:
		var next := Goal.choose(shop, taps, goal)
		if not goal.is_empty() and Goal.is_pending(shop, goal) and [next.kind, next.id] != [goal.kind, goal.id]:
			goal_changes += 1
		goal = next
	while Goal.is_pending(shop, goal):
		if goal.kind == &"kelas":
			if not shop.upgrade_class():
				return
			class_times.append(time)
			_note(&"kelas", shop.shop_class)
		elif shop.buy(goal.id):
			_note(goal.id, shop.levels[goal.id])
		else:
			return


func _spend() -> void:
	for i in 100:
		if shop.can_upgrade_class():
			shop.upgrade_class()
			class_times.append(time)
			_note(&"kelas", shop.shop_class)
			_target = &""
			continue
		if _target == &"" or (policy == &"cermat" and roundi(time * TICKS) % 20 == 0):
			_target = _cheapest() if policy == &"murah" else _best()
		if _target == &"" or not shop.buy(_target):
			return
		_note(_target, shop.levels[_target])
		_target = &""


func _note(id: StringName, level: int) -> void:
	bought.append({"id": id, "time": time, "level": level, "chosen": not _forced,
			"wait": time - (bought.back().time if not bought.is_empty() else 0.0)})


func _cheapest() -> StringName:
	var best := &""
	for id: StringName in shop.levels:
		if shop.cost(id) >= 0 and (best == &"" or shop.cost(id) < shop.cost(best)):
			best = id
	return best


## Perkiraan penghasilan per detik bermain, termasuk Mode Ramai dan penghasilan luring.
func income() -> float:
	var rate := taps if not (quit_taps and shop.levels[&"karyawan"] > 0) else 0.0
	var result := Goal.income(shop, rate)
	if session > 0 and result > 0.0:
		result += float(shop.offline_income(away)) / session
	return result


## Pembelian dengan waktu balik modal tercepat. Bisa berupa langkah pertama dari beberapa
## pembelian: menuju lonjakan harga berikutnya, atau melonggarkan beberapa batas sekaligus.
func _best() -> StringName:
	_forced = false
	var now := income()
	var saved := shop.levels.duplicate()
	var best := &""
	var best_ratio := 0.0
	for id: StringName in saved:
		var steps := 1
		if Balance.GOODS.has(id):
			for milestone in Balance.MILESTONES:
				if milestone > saved[id]:
					steps = milestone - saved[id]
					break
		var spent := 0
		for i in steps:
			var price := shop.cost(id)
			if price < 0:
				break
			spent += price
			shop.levels[id] += 1
			if i == 0 or i == steps - 1:
				var ratio := (income() - now) / spent
				if ratio > best_ratio:
					best_ratio = ratio
					best = id
		shop.levels[id] = saved[id]
	# Pilihan pertama harus terjangkau lebih dulu; yang membatasi dinaikkan berurutan.
	var first := &""
	var total := 0
	for i in 5:
		var pick := Goal.loosen(shop, taps)
		if pick == &"":
			break
		if first == &"":
			first = pick
		total += shop.cost(pick)
		shop.levels[pick] += 1
		var ratio := (income() - now) / total
		if ratio > best_ratio * 1.0001:
			best_ratio = ratio
			best = first
	shop.levels.assign(saved)
	if shop.class_cost() < 0 or (policy != &"cermat" and best != &""):
		return best
	return _plan_class(best, best_ratio, now)


## Menabung untuk kelas berikutnya, kecuali pembelian yang balik modal sebelum tabungan cukup.
func _plan_class(best: StringName, ratio: float, now: float) -> StringName:
	var missing := 0
	var need_id := &""
	for need in shop.class_requirements():
		if need.have < need.needed:
			missing += shop.cost(need.id)
			need_id = need.id if need_id == &"" else need_id
	if now <= 0.0:
		return best
	var wait := maxf(0.0, shop.class_cost() + missing - shop.money) / now
	if best != &"" and ratio * wait > 1.0:
		return best
	_forced = need_id != &""
	return need_id


## Penghasilan nyata tanpa ketukan dibagi penghasilan dengan ketukan, dari keadaan ini.
func idle_share(seconds := 200) -> float:
	var totals := []
	for rate: float in [0.0, taps]:
		var copy := Shop.from_dict(shop.to_dict())
		var before := copy.lifetime
		var sum := 0.0
		for i in seconds * TICKS:
			sum += rate / TICKS
			while sum >= 1.0:
				sum -= 1.0
				copy.tap()
			copy.step()
			if rate > 0.0:
				copy.start_rush()
		totals.append(float(copy.lifetime - before))
	return totals[0] / totals[1]


## Jeda terpanjang tanpa pembelian sampai `until`, termasuk jeda yang masih berjalan.
func longest_gap(until: float) -> float:
	var last := 0.0
	var longest := 0.0
	for entry in bought:
		if entry.time > until:
			break
		longest = maxf(longest, entry.time - last)
		last = entry.time
	return maxf(longest, minf(time, until) - last)
