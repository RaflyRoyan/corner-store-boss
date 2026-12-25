extends SceneTree
## Laporan tempo lengkap untuk dibaca manusia, bukan bagian dari test.
## godot --headless --path . -s tests/balance_report.gd -- [pemain] [jam] [seed]
## Tanpa nama pemain semuanya dijalankan berurutan.

const Players := preload("res://tests/players.gd")
const VARIANTS := {
	"murah": {"policy": &"murah"},
	"untung": {"policy": &"untung"},
	"cermat": {"policy": &"cermat"},
	"tujuan": {"policy": &"tujuan"},
	"cepat": {"policy": &"cermat", "taps": 8.0},
	"singgah": {"policy": &"cermat", "session": 300, "away": 7200},
	"santai": {"policy": &"cermat", "quit_taps": true},
}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var hours := args[1].to_float() if args.size() > 1 else 4.0
	var game_seed := args[2].to_int() if args.size() > 2 else 1
	for title: String in VARIANTS:
		if args.is_empty() or args[0] == title or args[0] == "semua":
			_report(title, hours, game_seed)
	quit()


func _report(title: String, hours: float, game_seed: int) -> void:
	var player = Players.create(VARIANTS[title], game_seed)
	var shares := []
	for i in roundi(hours * 4):
		player.play(900)
		if not player.quit_taps:
			shares.append("%d" % roundi(100 * player.idle_share(200)))
	var bought: Array[Dictionary] = player.bought
	print("== %s, seed %d, %.1f jam" % [title, game_seed, hours])
	print("beli pertama %.1f dtk | jeda terlama 10 menit %.1f dtk, seluruhnya %.0f dtk | Mode Ramai pertama %.0f dtk" % [
			bought[0].time, player.longest_gap(600), player.longest_gap(INF), player.first_rush])
	print("kelas (menit): %s | uang %s, total %s, per detik %s" % [
			player.class_times.map(func(t: float) -> String: return "%.1f" % (t / 60)),
			String.num_scientific(player.shop.money), String.num_scientific(player.shop.lifetime),
			String.num_scientific(player.income())])
	print("bagian tanpa ketukan (persen) tiap 15 menit: " + " ".join(shares))
	var waits := bought.duplicate()
	waits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.wait > b.wait)
	print("jeda terpanjang: " + ", ".join(waits.slice(0, 8).map(func(e: Dictionary) -> String:
		return "%s %d (%.0f dtk, menit %.1f)" % [e.id, e.level, e.wait, e.time / 60])))
	var early := waits.filter(func(e: Dictionary) -> bool: return e.time <= 600.0)
	print("jeda terpanjang 10 menit pertama: " + ", ".join(early.slice(0, 5).map(func(e: Dictionary) -> String:
		return "%s %d (%.0f dtk, menit %.1f)" % [e.id, e.level, e.wait, e.time / 60])))
	var full := []
	for i in 4:
		full.append("%d" % roundi(100 * player.full_time[i] / maxf(1.0, player.class_time[i])))
	print("toko penuh %% per kelas: %s | luring %d%%" % [" ".join(full), roundi(100.0 * player.offline_total / player.shop.lifetime)])
	for id: StringName in player.shop.levels:
		var times := bought.filter(func(e: Dictionary) -> bool: return e.id == id) \
				.map(func(e: Dictionary) -> float: return e.time / 60)
		if not times.is_empty():
			var chosen := bought.filter(func(e: Dictionary) -> bool: return e.id == id and e.chosen).size()
			print("  %-10s tk %3d  %3dx, pilihan terbaik %3dx  menit %6.1f - %6.1f, tengah %6.1f" % [
					id, player.shop.levels[id], times.size(), chosen, times[0], times.back(), times[times.size() / 2]])
