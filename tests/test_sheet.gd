extends "res://tests/ui_case.gd"
## Panel upgrade: tersembunyi sampai tombolnya diketuk, dan mudah ditutup.


func _init() -> void:
	slot = "test_sheet_toko"


func test_shop_fills_the_screen_until_the_button_is_pressed() -> void:
	var before := tree.root.size
	for tall in [1080, 1280, 1600]:
		tree.root.size = Vector2i(720, tall)
		var main := await _new_game()
		var view: Vector2 = main.get_viewport_rect().size
		check(not main.sheet.visible and not main.list.is_visible_in_tree(), "%d: upgrade tidak boleh tampil sendiri" % tall)
		check(main.scene.size.y >= view.y * 0.74, "%d: toko hanya %.0f dari %.0f" % [tall, main.scene.size.y, view.y])
		await _check_layout(main, "%d toko" % tall)
		_real_tap(_middle(main.upgrade_button))
		await _wait(0.5)
		check(main.sheet.visible and main.list.is_visible_in_tree(), "%d: tombol harus membuka panel" % tall)
		check(main.sheet.panel.get_global_rect().position.y >= main.header.get_global_rect().end.y, "%d: uang harus tetap terlihat" % tall)
		check(main.sheet.panel.get_global_rect().end.y <= view.y + 1.0, "%d: panel keluar layar" % tall)
		await _finish(main)
	tree.root.size = before


func test_outside_close_button_and_back_close_the_sheet() -> void:
	var main := await _new_game()
	for way in 3:
		_real_tap(_middle(main.upgrade_button))
		await _wait(0.5)
		check(main.sheet.is_open, "cara %d: harus terbuka" % way)
		match way:
			0:
				_real_tap(Vector2(360, main.sheet.panel.get_global_rect().position.y - 60.0))
			1:
				_real_tap(_middle(main.sheet.close_button))
			2:
				main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		await _wait(0.4)
		check(not main.sheet.is_open and not main.sheet.visible, "cara %d: harus tertutup" % way)
		check(not main.dialog.visible, "cara %d: tidak boleh sekalian menanyakan keluar" % way)
	check(main.shop.customers.is_empty(), "menutup panel bukan ketukan toko")
	await _finish(main)


## Pemain biasanya sedang mengetuk cepat saat jari lain menekan tombol Upgrade.
func test_fast_tapping_does_not_close_it_at_once() -> void:
	var main := await _new_game()
	_real_tap(_middle(main.upgrade_button))
	_real_tap(Vector2(360, main.header.get_global_rect().end.y + 40.0))
	check(main.sheet.is_open, "ketukan yang masih berjalan tidak boleh menutup panel")
	await _finish(main)


func test_shop_keeps_running_behind_the_sheet() -> void:
	var main := await _new_game()
	main.shop.levels[&"karyawan"] = 5
	await _open_sheet(main)
	_run(main, 20.0)
	check(main.shop.money > 0, "toko harus tetap berjalan")
	await _finish(main)


func test_closing_stops_a_hold() -> void:
	var main := await _rich_game()
	await _open_sheet(main)
	var at := _middle(main.list.rows[&"beras"].button)
	_real(0, at, true)
	await _wait(0.6)
	main.sheet.close()
	var level: int = main.shop.levels[&"beras"]
	check(level > 1, "contoh harus sedang membeli")
	await _wait(0.4)
	_real(0, at, false)
	check(main.shop.levels[&"beras"] == level, "panel tertutup tetap membeli")
	await _finish(main)


## Panel yang masih bergerak naik belum boleh dipakai membeli.
func test_moving_sheet_does_not_buy() -> void:
	var main := await _rich_game()
	main.sheet.close()
	await _wait(0.4)
	main.sheet.open()
	await tree.process_frame
	var button: Button = main.list.rows[&"beras"].button
	button.button_down.emit()
	button.button_up.emit()
	button.pressed.emit()
	check(main.shop.levels[&"beras"] == 1, "membeli saat panel masih bergerak")
	await _finish(main)


func test_button_says_what_can_be_bought() -> void:
	var main := await _new_game()
	check("Kurang Rp" in main.upgrade_button.detail_text(), main.upgrade_button.detail_text())
	give_money(main.shop, 60000)
	main.refresh()
	check(main.upgrade_button.detail_text() == "1 bisa dibeli", main.upgrade_button.detail_text())
	_ready_for_class(main)
	main.show_goal({"kind": &"kelas", "id": &"", "level": 1, "from": 0})
	check(main.upgrade_button.detail_text() == "Siap naik kelas!", main.upgrade_button.detail_text())
	main.shop.money = 0
	main.refresh()
	check("Naik kelas: kurang" in main.upgrade_button.detail_text(), main.upgrade_button.detail_text())
	await _finish(main)


func test_opens_at_the_suggested_row() -> void:
	var main := await _new_game()
	for id: StringName in [&"penjaga", &"minyak", &"kasir"]:
		main.show_goal({"kind": &"beli", "id": id, "level": 1, "from": 0})
		_real_tap(_middle(main.upgrade_button))
		await _wait(0.6)
		var row: UpgradeRow = main.list.rows[id]
		check(row.advised, "%s harus bertanda Saran" % id)
		check(main.list.scroll.get_global_rect().grow(1.0).encloses(row.get_global_rect()), "%s harus terlihat" % id)
		main.sheet.close()
		await _wait(0.4)
	main.show_goal({"kind": &"kelas", "id": &"", "level": 1, "from": 0})
	_real_tap(_middle(main.upgrade_button))
	check(main.list.tab == 2, "tujuan kelas membuka tab kelas")
	await _finish(main)


func test_notice_does_not_cover_the_buttons() -> void:
	var main := await _new_game()
	main._say_notice("Permainan gagal disimpan. Kamu tetap bisa bermain, tetapi kemajuan baru hilang jika aplikasi ditutup.")
	await tree.process_frame
	await tree.process_frame
	for button: Control in [main.upgrade_button, main.rush_button, main.header.settings]:
		check(not main.notice.get_global_rect().intersects(button.get_global_rect()), "pemberitahuan menutupi tombol")
	await _finish(main)


func test_digits_have_equal_width() -> void:
	var font := ShopTheme.font(600)
	var widths := {}
	for digit in 10:
		widths[snappedf(font.get_string_size(str(digit).repeat(10), HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x, 0.5)] = true
	check(widths.size() == 1, "lebar angka berbeda: %s" % [widths.keys()])


func _ready_for_class(main: Control) -> void:
	ready_for_class(main.shop)
	main.refresh()
