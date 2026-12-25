extends "res://tests/ui_case.gd"
## Menahan, menggeser, dan menggulir dengan jari sungguhan lewat Input.


func _init() -> void:
	slot = "test_hold_toko"


func test_list_never_moves_by_itself_under_the_finger() -> void:
	var main := await _rich_game()
	main.shop.shop_class = 0
	main.list.show_tab(1)
	await _wait(0.2)
	main.list.scroll.scroll_vertical = 2000
	await _wait(0.2)
	var before: int = main.list.scroll.scroll_vertical
	check(before > 0, "daftar uji harus bisa digulir")
	fill_shop(main.shop)
	main._on_scene_tapped(Vector2(300, 300))
	check("penuh" in main.scene.full_text(), "contoh harus penuh")
	await _wait(0.2)
	check(main.list.scroll.scroll_vertical == before, "daftar bergeser sendiri dari %d ke %d" % [before, main.list.scroll.scroll_vertical])
	await _finish(main)


func test_opening_a_dialog_stops_the_hold() -> void:
	var main := await _rich_game()
	var at := _middle(main.list.rows[&"beras"].button)
	_real(0, at, true)
	await _wait(0.6)
	check(main.shop.levels[&"beras"] > 1, "menahan harus membeli")
	_real_tap(_middle(main.header.settings), 1)
	check(main.dialog.visible, "pengaturan harus terbuka")
	var level: int = main.shop.levels[&"beras"]
	await _wait(0.5)
	check(main.shop.levels[&"beras"] == level, "membeli %d kali di balik dialog" % (main.shop.levels[&"beras"] - level))
	main.dialog.cancel()
	await _wait(0.3)
	_real(0, at, false)
	check(main.shop.levels[&"beras"] == level, "menutup dialog tidak melanjutkan pembelian")
	await _finish(main)


func test_dialog_also_cancels_a_press_that_has_not_bought_yet() -> void:
	var main := await _rich_game()
	var at := _middle(main.list.rows[&"beras"].button)
	_real(0, at, true)
	main._on_back()
	_real(0, at, false)
	await _wait(0.1)
	check(main.shop.levels[&"beras"] == 1, "jari yang diangkat di balik dialog tidak boleh membeli")
	await _finish(main)


func test_sliding_off_stops_and_does_not_resume() -> void:
	var main := await _rich_game()
	var button: Button = main.list.rows[&"beras"].button
	var at := _middle(button)
	_real(0, at, true)
	await _wait(0.6)
	var away := at - Vector2(button.size.x, 0)
	_slide(0, at, away)
	var level: int = main.shop.levels[&"beras"]
	await _wait(0.4)
	check(main.shop.levels[&"beras"] == level, "tetap membeli %d kali di luar tombol" % (main.shop.levels[&"beras"] - level))
	_slide(0, away, at)
	await _wait(0.6)
	_real(0, at, false)
	check(main.shop.levels[&"beras"] == level, "kembali ke tombol tidak melanjutkan")
	_real_tap(at)
	check(main.shop.levels[&"beras"] == level + 1, "tekanan baru harus berfungsi")
	await _finish(main)


## Jari kedua yang menahan juga berhenti saat bergeser keluar.
func test_second_finger_slides_off_too() -> void:
	var main := await _rich_game()
	var button: Button = main.list.rows[&"beras"].button
	var at := _middle(button)
	_real(0, _middle(main.scene), true)
	_real(1, at, true)
	await _wait(0.6)
	check(main.shop.levels[&"beras"] > 1, "jari kedua harus bisa menahan")
	_slide(1, at, at - Vector2(button.size.x, 0))
	var level: int = main.shop.levels[&"beras"]
	await _wait(0.3)
	check(main.shop.levels[&"beras"] == level, "jari kedua tetap membeli di luar tombol")
	_real(1, at - Vector2(button.size.x, 0), false)
	_real(0, _middle(main.scene), false)
	await _finish(main)


func test_stopping_a_moving_list_does_not_buy() -> void:
	var main := await _rich_game()
	var levels: Dictionary = main.shop.levels.duplicate()
	await _throw_list(main)
	var start: int = main.list.scroll.scroll_vertical
	await tree.process_frame
	await tree.process_frame
	check(main.list.scroll.scroll_vertical != start, "daftar uji harus masih meluncur")
	var button := _visible_button(main)
	var at := _middle(button)
	_real(0, at, true)
	await _wait(0.03)
	_real(0, at, false)
	await _wait(0.1)
	check(main.shop.levels == levels, "menghentikan daftar tidak boleh membeli")
	await _wait(0.4)
	_real_tap(_middle(_visible_button(main)))
	check(main.shop.levels != levels, "setelah berhenti, ketukan harus membeli")
	await _finish(main)


func test_scrolling_stops_the_hold() -> void:
	var main := await _rich_game()
	var at := _middle(main.list.rows[&"mi"].button)
	_real(0, at, true)
	await _wait(0.5)
	for i in 6:
		_slide(0, at, at - Vector2(0, 8))
		at.y -= 8
		await tree.process_frame
	check(main.list.scroll.scroll_vertical > 0, "daftar harus tergulir")
	var level: int = main.shop.levels[&"mi"]
	await _wait(0.4)
	check(main.shop.levels[&"mi"] == level, "menggulir harus menghentikan pembelian")
	_real(0, at, false)
	await _finish(main)


func test_pause_stops_the_hold() -> void:
	var main := await _rich_game()
	var at := _middle(main.list.rows[&"beras"].button)
	_real(0, at, true)
	await _wait(0.6)
	main.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var level: int = main.shop.levels[&"beras"]
	await _wait(0.3)
	main.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await _wait(0.3)
	check(level > 1 and main.shop.levels[&"beras"] == level, "berhenti saat aplikasi ditinggalkan")
	_real(0, at, false)
	await _finish(main)


func test_changing_tab_stops_the_hold() -> void:
	var main := await _rich_game()
	var at := _middle(main.list.rows[&"beras"].button)
	_real(0, at, true)
	await _wait(0.6)
	_real_tap(_middle(main.list.tabs[1]), 1)
	check(main.list.tab == 1, "tab harus berganti")
	var levels: Dictionary = main.shop.levels.duplicate()
	await _wait(0.4)
	check(levels[&"beras"] > 1 and main.shop.levels == levels, "berganti tab harus menghentikan pembelian")
	_real(0, at, false)
	await _wait(0.1)
	check(main.shop.levels == levels, "mengangkat jari di tab lain tidak membeli")
	await _finish(main)


func test_class_button_does_not_repeat() -> void:
	var main := await _new_game()
	for id: StringName in main.shop.levels:
		main.shop.levels[id] = Balance.GOODS_MAX[3] if Balance.GOODS.has(id) else Balance.UPGRADES[id].max[3]
	give_money(main.shop, 9000000000000000)
	await _open_sheet(main)
	main.list.show_tab(2)
	await _wait(0.2)
	var at := _middle(main.list.class_view.button)
	_real(0, at, true)
	await _wait(0.9)
	check(main.shop.shop_class == 0, "menahan tidak menaikkan kelas")
	_real(0, at, false)
	check(main.shop.shop_class == 1, "satu ketukan satu kelas, sekarang %d" % main.shop.shop_class)
	await _finish(main)


func _throw_list(main: Control) -> void:
	var at := _middle(main.list.rows[&"mi"].button)
	_real(0, at, true)
	for i in 5:
		_slide(0, at, at - Vector2(0, 30))
		at.y -= 30
		await _wait(0.016)
	_real(0, at, false)
	await tree.process_frame


func _visible_button(main: Control) -> Button:
	var view: Rect2 = main.list.scroll.get_global_rect()
	for id: StringName in Balance.GOODS:
		var button: Button = main.list.rows[id].button
		if view.has_point(_middle(button)):
			return button
	return null
