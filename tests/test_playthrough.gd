extends "res://tests/ui_case.gd"
## Tiga menit pertama dimainkan lewat layar utama yang asli: ketukan dan tombol beli disentuh,
## lalu aplikasi ditutup dan dibuka lagi di tengahnya.

const TICK := 0.1

var bought := 0


func _init() -> void:
	slot = "test_playthrough_toko"


func test_first_three_minutes() -> void:
	var main := await _new_game()
	await _play(main, 90.0)
	var half := bought
	check(half >= 3, "dalam 90 detik baru membeli %d kali" % half)
	check(_all_money_shown(main), "uang yang dimunculkan %d, diterima %d" % [main.scene.money_shown, main.shop.lifetime])

	# Tutup dan buka lagi pada detik yang sama: tidak ada yang hilang atau bertambah.
	main._save_now()
	var before: Dictionary = main.shop.to_dict()
	await _close(main)
	main = await _open_app()
	check(main.shop.to_dict() == before, "permainan harus berlanjut persis dari simpanan")
	check(not main.dialog.visible, "tidak ada dialog karena tidak pergi")
	check(main.scene.shown_count() + main.scene.unseen == main.shop.customers.size(), "pembeli harus kembali tampil")

	var earned: int = main.shop.lifetime
	await _play(main, 90.0)
	check(bought >= half + 2, "paruh kedua hanya membeli %d kali" % (bought - half))
	check(_all_money_shown(main, earned), "uang setelah dibuka lagi tidak cocok")
	await _finish(main)


## Setelah dimuat, permainan berjalan persis sama dengan yang tidak pernah ditutup.
func test_reloaded_shop_plays_on_identically() -> void:
	var main := await _new_game()
	await _play(main, 40.0)
	main._save_now()
	var twin := Shop.from_dict(main.shop.to_dict())
	await _close(main)
	main = await _open_app()
	for i in 600:
		if i % 3 == 0:
			main._on_scene_tapped(Vector2(300, 300))
			twin.tap()
		main._process(TICK)
		twin.step()
	check(main.shop.to_dict() == twin.to_dict(), "permainan yang dimuat harus sama dengan kembarannya")
	await _finish(main)


## Mengetuk lima kali per detik dan membeli yang termurah begitu mampu.
func _play(main: Control, seconds: float) -> void:
	var spot: Vector2 = main.scene.get_global_rect().get_center()
	for i in roundi(seconds / TICK):
		if i % 2 == 0:
			_touch(0, spot, true)
			_touch(0, spot, false)
		main._process(TICK)
		main.scene._process(TICK)
		if main.shop.rush_meter >= 1.0:
			_tap_button(main.rush_button)
			check(main.shop.rush_left > 0.0, "Mode Ramai harus mulai")
		if not _matches(main):
			check(false, "detik %.1f: layar tidak cocok dengan permainan" % (i * TICK))
			return
		var id := _affordable(main.shop)
		if id != &"":
			await _buy(main, id)


func _matches(main: Control) -> bool:
	return _has_text(main.header, Format.steady(main.shop.money)) \
			and main.scene.shown_count() + main.scene.unseen == main.shop.customers.size()


func _affordable(shop: Shop) -> StringName:
	var best := &""
	for id: StringName in shop.levels:
		if shop.can_buy(id) and (best == &"" or shop.cost(id) < shop.cost(best)):
			best = id
	return best


## Membuka tab, menggulir ke barisnya, lalu menyentuh tombolnya.
func _buy(main: Control, id: StringName) -> void:
	_tap_button(main.upgrade_button)
	main.list.open(id)
	# Panel dan daftar yang masih bergerak belum boleh dipakai membeli.
	main.sheet._process(1.0)
	for i in 4:
		await tree.process_frame
	await _wait(UpgradeList.STILL_AFTER + 0.05)
	var level: int = main.shop.levels[id]
	var money: int = main.shop.money - main.shop.cost(id)
	_tap_button(main.list.rows[id].button)
	if main.shop.levels[id] == level + 1 and main.shop.money == money:
		bought += 1
	else:
		check(false, "menyentuh tombol beli %s tidak membeli tepat sekali" % id)
	_tap_button(main.sheet.close_button)
	main.sheet._process(1.0)
	check(not main.sheet.visible, "tombol X harus menutup panel")


func _tap_button(button: Button) -> void:
	var at := button.get_global_rect().get_center()
	_touch(1, at, true)
	_touch(1, at, false)


## Menunggu angka terakhir muncul tanpa memajukan permainan, lalu membandingkan jumlahnya.
func _all_money_shown(main: Control, before := 0) -> bool:
	for i in 20:
		main.scene._process(TICK)
	return main.scene.money_shown == main.shop.lifetime - before
