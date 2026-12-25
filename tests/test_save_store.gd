extends "res://tests/test_case.gd"

const PATH := "user://uji_toko.json"
const NOW := 1_790_000_000


## Permainan yang sedang berjalan: ada yang menunggu, ada yang dilayani, dan pecahan pembeli.
func _sample(game_seed := -1234567890123456789, rush := true) -> Shop:
	var shop := Shop.start(game_seed)
	for level: Array in [[&"karyawan", 3], [&"promosi", 3], [&"meja", 1], [&"kasir", 3], [&"air", 4],
			[&"mi", 12], [&"perluasan", 2], [&"keranjang", 2], [&"pesta", 1], [&"penjaga", 2]]:
		while shop.levels[level[0]] < level[1]:
			shop.money = Balance.MAX_MONEY
			shop.buy(level[0])
	shop.money = 0
	for i in 20000:
		_advance(shop, i)
		if shop.rush_meter >= 1.0 and rush:
			shop.start_rush()
			break
	for i in 37:
		_advance(shop, i)
	return shop


func _advance(shop: Shop, i: int) -> void:
	if i % 2 == 0:
		shop.tap()
	shop.step()


func _cleanup() -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("uji_toko"):
			DirAccess.remove_absolute("user://" + file)
	if DirAccess.dir_exists_absolute(PATH + ".tmp"):
		DirAccess.remove_absolute(PATH + ".tmp")


func _write(text: String, path := PATH) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_default_path() -> void:
	check(SaveStore.DEFAULT_PATH == "user://toko.json" and SaveStore.VERSION == 1, "berkas baru versi 1")


func test_missing_file() -> void:
	_cleanup()
	check(SaveStore.load_state(PATH) == {"status": &"kosong", "shop": null, "saved_at": 0}, "kosong")


## Permainan berlanjut persis sama setelah dimuat, di tengah layanan dan Mode Ramai.
func test_round_trip_continues_identically() -> void:
	for rush in [true, false]:
		_cleanup()
		var shop := _sample(5, rush)
		check((shop.rush_left > 0.0) == rush, "contoh Mode Ramai")
		check(shop.customers.any(func(c: Dictionary) -> bool: return c.till >= 0 and c.progress > 0.0), "contoh dilayani")
		check(shop.customers.any(func(c: Dictionary) -> bool: return c.till < 0), "contoh menunggu")
		check(shop._tap_units > 0 and shop._auto_units > 0, "contoh pecahan")
		check(SaveStore.save(shop, NOW, PATH) and not FileAccess.file_exists(PATH + ".tmp"), "tersimpan")
		var result := SaveStore.load_state(PATH)
		_cleanup()
		check(result.status == &"ok" and result.saved_at == NOW and typeof(result.saved_at) == TYPE_INT, "status dan waktu")
		var loaded: Shop = result.shop
		if loaded == null:
			check(false, "tidak termuat")
			return
		check(loaded.to_dict() == shop.to_dict() and loaded.customers == shop.customers, "keadaan sama")
		check(loaded.rush_meter == shop.rush_meter and loaded.rush_left == shop.rush_left, "Mode Ramai sama")
		check(loaded.levels.keys() == shop.levels.keys(), "urutan tingkat tetap")
		for id in loaded.levels:
			check(typeof(id) == TYPE_STRING_NAME and typeof(loaded.levels[id]) == TYPE_INT, "tipe tingkat")
		for c in loaded.customers:
			check(typeof(c.amount) == TYPE_INT and typeof(c.items.keys()[0]) == TYPE_STRING_NAME, "tipe pembeli")
		shop.take_events()
		for i in 600:
			_advance(shop, i)
			_advance(loaded, i)
		check(loaded.to_dict() == shop.to_dict(), "lanjutan sama")
		check(loaded.take_events() == shop.take_events(), "kejadian sama")


func test_tap_limit_survives_loading() -> void:
	_cleanup()
	var shop := Shop.start(1)
	for i in 3:
		shop.money = Balance.MAX_MONEY
		shop.buy(&"perluasan")
	shop.money = 0
	for i in 12:
		shop.tap()
	SaveStore.save(shop, NOW, PATH)
	var loaded: Shop = SaveStore.load_state(PATH).shop
	_cleanup()
	check(loaded != null and loaded.tap() == 0, "jatah ketukan tidak diperbarui dengan memuat ulang")


func test_huge_money_is_exact() -> void:
	_cleanup()
	var shop := Shop.start(1)
	shop.money = 1_234_567_890_123_456_789
	shop.lifetime = shop.money + 1
	SaveStore.save(shop, NOW, PATH)
	var loaded: Shop = SaveStore.load_state(PATH).shop
	_cleanup()
	check(loaded != null and loaded.money == shop.money and loaded.lifetime == shop.lifetime, "uang persis")


func test_corrupt_files() -> void:
	_cleanup()
	SaveStore.save(_sample(), NOW, PATH)
	var good := FileAccess.get_file_as_string(PATH)
	for text: String in ["", "bukan json", "[]", "{}", "null", good.left(good.length() / 2), good + "x"]:
		_write(text)
		var result := SaveStore.load_state(PATH)
		check(result == {"status": &"rusak", "shop": null, "saved_at": 0}, "ditolak: %s" % text.left(20))
		check(FileAccess.get_file_as_string(PATH) == text, "berkas tidak diubah")
	_cleanup()


func test_version_and_time_are_checked() -> void:
	_cleanup()
	SaveStore.save(_sample(), NOW, PATH)
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	for change: Array in [["version", 2], ["version", "1"], ["version", null], ["saved_at", -1],
			["saved_at", 1.5], ["saved_at", "x"], ["saved_at", null]]:
		var bad := data.duplicate(true)
		bad[change[0]] = change[1]
		_write(JSON.stringify(bad))
		check(SaveStore.load_state(PATH).status == &"rusak", "%s ditolak" % [change])
	_write(JSON.stringify(data))
	check(SaveStore.load_state(PATH).status == &"ok", "data asli diterima")
	_cleanup()


## Setiap kunci yang hilang, salah tipe, atau di luar batas ditolak tanpa error mesin.
func test_impossible_states() -> void:
	var good := _sample().to_dict()
	check(Shop.from_dict(good) != null, "data asli diterima")
	check(Shop.from_dict({}) == null, "kosong ditolak")
	for key: String in good:
		var bad := good.duplicate(true)
		bad.erase(key)
		check(Shop.from_dict(bad) == null, "%s hilang" % key)
		for junk: Variant in [null, "x", -1, 1.5, NAN, INF, 1e300, [], {}, true, "99999999999999999999"]:
			bad = good.duplicate(true)
			bad[key] = junk
			check(Shop.from_dict(bad) == null, "%s = %s" % [key, junk])
	var first: Dictionary = good.customers[0]
	check(first.till == 0 or first.till == 1, "contoh: yang pertama sedang dilayani")
	var changes := {
		"uang lebih dari penghasilan": func(d: Dictionary) -> void: d.money = str(d.lifetime.to_int() + 1),
		"uang di atas batas": func(d: Dictionary) -> void: d.lifetime = str(Balance.MAX_MONEY + 1),
		"kelas tanpa syarat": func(d: Dictionary) -> void: d.shop_class = 1,
		"kelas 4": func(d: Dictionary) -> void: d.shop_class = 4,
		"tingkat terlalu tinggi": func(d: Dictionary) -> void: d.levels["mi"] = 26,
		"tingkat pecahan": func(d: Dictionary) -> void: d.levels["mi"] = 2.5,
		"barang awal tertutup": func(d: Dictionary) -> void: d.levels["beras"] = 0,
		"tingkat asing": func(d: Dictionary) -> void: d.levels["emas"] = 1,
		"tingkat kurang": func(d: Dictionary) -> void: d.levels.erase("mi"),
		"meteran terisi saat ramai": func(d: Dictionary) -> void: d.rush_count = 5,
		"ramai terlalu lama": func(d: Dictionary) -> void: d.rush_ticks = 116,
		"meteran lebih dari penuh": func(d: Dictionary) -> void:
			d.rush_ticks = 0
			d.rush_count = 151,
		"terlalu banyak ketukan": func(d: Dictionary) -> void: d.taps = [6, 7, 0, 0, 0, 0, 0, 0, 0, 0],
		"pecahan ketukan": func(d: Dictionary) -> void: d.tap_units = Shop.TAP_UNIT,
		"pecahan karyawan": func(d: Dictionary) -> void: d.auto_units = Shop.AUTO_UNIT,
		"kerja kasir penuh": func(d: Dictionary) -> void: d.work[0] = Shop.WORK_UNIT,
		"kerja kasir yang belum ada": func(d: Dictionary) -> void: d.work[2] = 1,
		"terlalu ramai": func(d: Dictionary) -> void:
			for i in 20:
				d.customers.append(d.customers.back().duplicate(true))
				d.customers.back().id = d.next_customer
				d.next_customer += 1,
		"nomor ganda": func(d: Dictionary) -> void: d.customers[1].id = d.customers[0].id,
		"nomor dari masa depan": func(d: Dictionary) -> void: d.next_customer = d.customers.back().id,
		"kasir ganda": func(d: Dictionary) -> void: d.customers[1].till = d.customers[0].till,
		"kasir yang belum ada": func(d: Dictionary) -> void: d.customers[0].till = 2,
		"melangkahi antrean": func(d: Dictionary) -> void: d.customers[0].till = -1,
		"dilayani sebelum siap": func(d: Dictionary) -> void:
			d.customers = [d.customers[0]]
			d.work = [0, 0, 0]
			d.customers[0].ready = d.tick + 1,
		"siap terlalu lama": func(d: Dictionary) -> void: d.customers.back().ready = d.tick + 21,
		"tanpa barang": func(d: Dictionary) -> void: d.customers[0].items = {},
		"barang asing": func(d: Dictionary) -> void: d.customers[0].items = {"emas": 1},
		"barang tertutup": func(d: Dictionary) -> void: d.customers[0].items = {"susu": 1},
		"jumlah barang nol": func(d: Dictionary) -> void: d.customers[0].items = {"mi": 0},
		"jumlah barang mustahil": func(d: Dictionary) -> void: d.customers[0].items = {"mi": 9},
		"bayaran terlalu besar": func(d: Dictionary) -> void: d.customers[0].amount = 99999999,
		"bayaran terlalu kecil": func(d: Dictionary) -> void: d.customers[0].amount = 1,
		"bukan pembeli": func(d: Dictionary) -> void: d.customers[0] = 3,
	}
	for title: String in changes:
		var bad := good.duplicate(true)
		changes[title].call(bad)
		check(Shop.from_dict(bad) == null, title)


## Penulisan yang gagal tidak merusak simpanan lama.
func test_failed_write_keeps_old_save() -> void:
	_cleanup()
	var shop := Shop.start(1)
	SaveStore.save(shop, NOW, PATH)
	var old := FileAccess.get_file_as_string(PATH)
	DirAccess.make_dir_absolute(PATH + ".tmp")
	check(not SaveStore.save(_sample(), NOW + 5, PATH), "gagal dilaporkan")
	check(FileAccess.get_file_as_string(PATH) == old, "simpanan lama utuh")
	DirAccess.remove_absolute(PATH + ".tmp")
	check(not SaveStore._replace(PATH + ".tmp", "isi", PATH), "berkas sementara hilang")
	var file := FileAccess.open(PATH + ".tmp", FileAccess.WRITE)
	file.store_string("terpotong")
	file.close()
	check(not SaveStore._replace(PATH + ".tmp", "terpotong di tengah", PATH), "isi tidak utuh")
	check(FileAccess.get_file_as_string(PATH) == old and not FileAccess.file_exists(PATH + ".tmp"), "tetap utuh dan bersih")
	_cleanup()


func test_negative_time_is_refused() -> void:
	_cleanup()
	check(not SaveStore.save(Shop.start(1), -1, PATH) and not FileAccess.file_exists(PATH), "waktu negatif")


func test_set_aside() -> void:
	_cleanup()
	check(not SaveStore.set_aside(PATH), "tidak ada berkas")
	for text in ["satu", "dua"]:
		_write(text)
		check(SaveStore.set_aside(PATH) and not FileAccess.file_exists(PATH), "dipindahkan")
	var kept := []
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("uji_toko.rusak-"):
			kept.append(FileAccess.get_file_as_string("user://" + file))
	kept.sort()
	check(kept == ["dua", "satu"], "keduanya tersimpan: %s" % [kept])
	_cleanup()


# --- Cadangan ---

## Dua simpanan berurutan: yang pertama menjadi cadangan.
func _save_twice() -> void:
	_cleanup()
	var shop := Shop.start(1)
	shop.money = 111
	shop.lifetime = 222
	SaveStore.save(shop, NOW, PATH)
	shop.money = 222
	SaveStore.save(shop, NOW + 10, PATH)


func test_backup_is_loaded_when_the_file_is_unusable() -> void:
	for damage: String in ["hilang", "", "{ rusak"]:
		_save_twice()
		if damage == "hilang":
			DirAccess.remove_absolute(PATH)
		else:
			_write(damage)
		var result := SaveStore.load_latest(PATH)
		check(result.status == &"ok" and result.from_backup, "cadangan harus dipakai saat %s" % damage)
		if result.status == &"ok":
			check(result.shop.money == 111 and result.saved_at == NOW, "isi dan waktu harus dari cadangan")
	_save_twice()
	var fine := SaveStore.load_latest(PATH)
	check(fine.shop.money == 222 and not fine.from_backup, "berkas utama didahulukan")
	_cleanup()


func test_bad_file_never_replaces_the_backup() -> void:
	for damage: String in ["", "{ rusak"]:
		_save_twice()
		var backup := FileAccess.get_file_as_string(SaveStore.backup_path(PATH))
		_write(damage)
		check(SaveStore.save(Shop.start(2), NOW + 20, PATH), "tetap bisa menyimpan")
		check(FileAccess.get_file_as_string(SaveStore.backup_path(PATH)) == backup, "cadangan tertimpa %s" % damage)
	_cleanup()


func test_failed_save_keeps_both_copies() -> void:
	_save_twice()
	DirAccess.make_dir_absolute(PATH + ".tmp")
	check(not SaveStore.save(Shop.start(2), NOW + 20, PATH), "gagal dilaporkan")
	DirAccess.remove_absolute(PATH + ".tmp")
	check(SaveStore.load_state(PATH).shop.money == 222, "utama utuh")
	check(SaveStore.load_state(SaveStore.backup_path(PATH)).shop.money == 111, "cadangan utuh")
	_cleanup()


func test_both_copies_unusable() -> void:
	_cleanup()
	check(SaveStore.load_latest(PATH).status == &"kosong", "belum pernah bermain")
	_write("{ rusak", SaveStore.backup_path(PATH))
	check(SaveStore.load_latest(PATH).status == &"rusak", "hanya cadangan rusak")
	_write("")
	check(SaveStore.load_latest(PATH).status == &"rusak", "keduanya rusak")
	_cleanup()


func test_erase_removes_both_copies() -> void:
	_save_twice()
	check(SaveStore.erase(PATH), "terhapus")
	check(SaveStore.load_latest(PATH).status == &"kosong", "tidak ada yang kembali")
	_cleanup()
