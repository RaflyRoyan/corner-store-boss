extends "res://tests/ui_case.gd"
## Dialog: jeda pelindung, keluar, dan menghapus kemajuan, dengan sentuhan sungguhan.


func _init() -> void:
	slot = "test_dialog_toko"


func test_quick_touch_does_not_confirm() -> void:
	var main := await _new_game()
	var done := [0]
	main.dialog.ask("Judul", "Isi", "Setuju", func() -> void: done[0] += 1)
	await tree.process_frame
	await tree.process_frame
	var at := _middle(_find(main.dialog, "Setuju"))
	_real_tap(at)
	check(done[0] == 0 and main.dialog.visible, "ketukan sebelum 350 ms tidak boleh menyetujui")
	await _wait(0.45)
	_real_tap(at)
	check(done[0] == 1 and not main.dialog.visible, "setelah itu harus berfungsi")
	await _finish(main)


func test_exit_button_really_quits() -> void:
	var output := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
			"-s", "res://tests/quit_app.gd"], output, true)
	check(code == 0, "aplikasi harus berhenti, kode %d: %s" % [code, "".join(output).right(400)])


## Mengetuk tempat yang sama berulang kali, dengan jeda berapa pun, tidak boleh menghapus.
func test_tapping_the_same_place_never_erases() -> void:
	var main := await _new_game()
	main.shop.levels[&"mi"] = 9
	for gap in [0.1, 0.4, 0.6]:
		_real_tap(_middle(main.header.settings))
		await _wait(0.5)
		var at := _middle(_find(main.dialog, "Mulai dari awal"))
		for i in 4:
			_real_tap(at)
			await _wait(gap)
		check(main.shop.levels[&"mi"] == 9, "terhapus oleh ketukan dengan jeda %.1f detik" % gap)
		main.dialog.hide()
	await _finish(main)


func test_erasing_needs_a_long_hold() -> void:
	var main := await _new_game()
	main.shop.levels[&"mi"] = 9
	main._ask_reset()
	await _wait(0.5)
	var at := _middle(_find(main.dialog, "Tahan"))
	_real(0, at, true)
	await _wait(0.7)
	_real(0, at, false)
	await _wait(0.1)
	check(main.shop.levels[&"mi"] == 9 and main.dialog.visible, "tahan sebentar belum menghapus")
	_real(0, at, true)
	_slide(0, at, at + Vector2(0, 300))
	await _wait(1.8)
	check(main.shop.levels[&"mi"] == 9, "bergeser keluar membatalkan")
	_real(0, at + Vector2(0, 300), false)
	_real(0, at, true)
	await _wait(1.9)
	_real(0, at, false)
	check(main.shop.levels[&"mi"] == 1 and not main.dialog.visible, "menahan cukup lama menghapus")
	await _finish(main)


func test_pending_purchase_is_saved_when_a_dialog_opens() -> void:
	var main := await _new_game()
	give_money(main.shop, 10000000)
	main.refresh()
	main.list.buy(&"mi")
	_run(main, 0.1)
	main.list.buy(&"mi")
	main._on_settings()
	check(_saved().status == &"ok" and _saved().shop.levels[&"mi"] == 3, "pembelian terakhir harus tersimpan")
	await _finish(main)
