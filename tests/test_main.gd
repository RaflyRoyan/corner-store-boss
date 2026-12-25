extends "res://tests/ui_case.gd"
## Uji layar utama: ketukan, belanja, kelas, simpanan, dan petunjuk.

## Folder ini tidak ada, sehingga menyimpan selalu gagal.
const BROKEN_SAVE := "user://test_main_tidak_ada/toko.json"


func _init() -> void:
	slot = "test_main_toko"


func test_opens_straight_into_the_shop() -> void:
	var main := await _new_game()
	check(main.shop != null and main.scene.is_visible_in_tree(), "toko harus langsung terbuka")
	check(_has_text(main.header, "Rp 0"), "uang harus tampil")
	check(not main.dialog.visible and not main.notice.visible, "tidak boleh ada dialog saat pertama kali")
	await _finish(main)


func test_layout_on_all_sizes() -> void:
	var before := tree.root.size
	for tall in [1080, 1280, 1600]:
		tree.root.size = Vector2i(720, tall)
		var main := await _new_game()
		var view: Vector2 = main.get_viewport_rect().size
		await _open_sheet(main)
		for tab in 3:
			main.list.show_tab(tab)
			await _check_layout(main, "%d tab %d" % [tall, tab])
			check(main.scene.size.y >= view.y * 0.74, "%d: adegan hanya %s dari %s" % [tall, main.scene.size, view])
			var list_rect: Rect2 = main.list.get_global_rect()
			check(list_rect.end.y <= view.y + 1.0 and main.list.scroll.size.y > 150, "%d: daftar %s" % [tall, main.list.scroll.size])
		await _finish(main)
	tree.root.size = before


func test_several_fingers_in_one_frame_reach_the_shop() -> void:
	var main := await _new_game()
	var area: Rect2 = main.scene.get_global_rect()
	for finger in 4:
		_touch(finger, area.position + Vector2(100 + finger * 150, area.size.y * 0.6), true)
	check(main.shop.customers.size() == 4, "4 jari mendatangkan %d pembeli" % main.shop.customers.size())
	check(main.scene.people_count() == 4, "semuanya harus langsung terlihat")
	await _finish(main)


## Jari pertama menahan tombol beli, jari kedua tetap mengetuk toko, dan sebaliknya.
func test_other_fingers_work_while_one_is_held() -> void:
	var main := await _new_game()
	give_money(main.shop, 1000000)
	main.refresh()
	var center := _middle(main.scene)
	_touch(0, center, true)
	_touch(1, _middle(main.upgrade_button), true)
	_touch(1, _middle(main.upgrade_button), false)
	check(main.sheet.is_open, "jari kedua harus bisa membuka panel")
	await _wait(0.5)
	main.list.show_tab(0)
	await _wait(0.2)
	var at := _middle(main.list.rows[&"mi"].button)
	_touch(1, at, true)
	_touch(1, at, false)
	check(main.shop.levels[&"mi"] == 2, "jari kedua harus bisa membeli, tingkat %d" % main.shop.levels[&"mi"])
	_touch(0, center, false)
	main.sheet.close()
	await _wait(0.4)
	_touch(0, _middle(main.rush_button), true)
	var before: int = main.shop.customers.size()
	_touch(1, center, true)
	check(main.shop.customers.size() == before + 1, "jari kedua harus bisa mengetuk toko")
	await _finish(main)


## Di HP setiap jari pertama juga menjadi mouse tiruan; satu ketukan tetap satu.
func test_real_touch_presses_once() -> void:
	var main := await _new_game()
	give_money(main.shop, 1000000)
	main.refresh()
	var center := _middle(main.scene)
	_real(0, center, true)
	_real(1, center + Vector2(80, 0), true)
	check(main.shop.customers.size() == 2, "dua jari harus dua pembeli, ada %d" % main.shop.customers.size())
	_real(1, center, false)
	_real(0, center, false)
	await _open_sheet(main)
	var at := _middle(main.list.rows[&"mi"].button)
	for i in 3:
		_real_tap(at)
	check(main.shop.levels[&"mi"] == 4, "tiga ketukan harus tiga pembelian, tingkat %d" % main.shop.levels[&"mi"])
	_real(0, _middle(main.header), true)
	_real_tap(at, 1)
	check(main.shop.levels[&"mi"] == 5, "jari kedua membeli sekali, tingkat %d" % main.shop.levels[&"mi"])
	_real(0, _middle(main.header), false)
	await _finish(main)


func test_full_shop_points_to_an_upgrade() -> void:
	var main := await _new_game()
	fill_shop(main.shop)
	main._on_scene_tapped(Vector2(300, 300))
	check("penuh" in main.scene.full_text(), "harus ada pesan penuh")
	check(main.list.advised in [&"kasir", &"meja", &"perluasan"], "harus menunjuk peningkatan: %s" % main.list.advised)
	check(main.list.advised in main.REMEDIES[main.shop.bottleneck()], "saran harus mengatasi penyebabnya")
	check(main.list.tabs[1].advised, "tab Toko harus ditandai")
	give_money(main.shop, 10000000)
	main.refresh()
	main.list.buy(main.list.advised)
	check(main.list.advised == &"" and not main.list.tabs[1].advised, "saran harus hilang setelah dibeli")
	await _finish(main)


func test_opening_the_tab_shows_the_advised_row() -> void:
	var main := await _new_game()
	await _open_sheet(main)
	for id: StringName in [&"meja", &"perluasan"]:
		main.list.show_tab(0)
		main.list.advise(id)
		main.list.show_tab(1)
		for i in 4:
			await tree.process_frame
		check(_row_visible(main, id), "baris %s harus terlihat utuh" % id)
	await _finish(main)


## Uang yang bertambah tidak mengganti tujuan; membelinya memilih yang baru.
func test_goal_is_steady_and_moves_on_after_buying() -> void:
	var main := await _new_game()
	_run(main, 0.2)
	var goal: Dictionary = main.goal
	var switches := 0
	for i in 40:
		_run(main, 0.25)
		main._on_scene_tapped(Vector2(300, 300))
		if [main.goal.kind, main.goal.id] != [goal.kind, goal.id]:
			switches += 1
			goal = main.goal
	check(switches <= 1, "tujuan berganti %d kali dalam 10 detik" % switches)
	give_money(main.shop, main.shop.cost(goal.id))
	while main.shop.levels[goal.id] < goal.level:
		give_money(main.shop, main.shop.cost(goal.id))
		main.list.buy(goal.id)
	_run(main, 0.1)
	check(Goal.is_pending(main.shop, main.goal), "tujuan baru harus segera dipilih")
	await _finish(main)


func test_every_class_requirement_is_shown() -> void:
	var main := await _new_game()
	await _open_sheet(main)
	main.list.show_tab(2)
	for index in Balance.CLASSES.size() - 1:
		main.shop.shop_class = index
		main.refresh()
		for need: Dictionary in main.shop.class_requirements():
			var table: Dictionary = Balance.GOODS if Balance.GOODS.has(need.id) else Balance.UPGRADES
			check(_has_text(main.list, "%s Tk %d" % [table[need.id].name, need.needed]), "syarat %s kelas %d harus tampil" % [need.id, index + 1])
	await _finish(main)


func test_rate_limit_is_not_called_full() -> void:
	var main := await _new_game()
	main.shop.levels[&"perluasan"] = 26
	for i in 30:
		main._on_scene_tapped(Vector2(300, 300))
	check(main.scene.full_text() == "", "batas ketukan bukan toko penuh")
	check(main.scene.effects.count(&"tap") > 12, "setiap ketukan tetap dibalas")
	await _finish(main)


func test_buying_updates_row_and_scene() -> void:
	var main := await _new_game()
	var row: UpgradeRow = main.list.rows[&"mi"]
	check(not row.button.affordable, "belum mampu saat uang nol")
	check(row.button.note != "" and "Rp" in row.button.price, "alasan dan biaya harus tertulis")
	give_money(main.shop, main.shop.cost(&"mi"))
	main.refresh()
	check(row.button.affordable, "harus bisa dibeli")
	row.button.pressed.emit()
	check(main.shop.levels[&"mi"] == 2 and main.shop.money == 0, "harus terbeli sekali")
	check(row.level_text() == "Tk 2" and main.scene.shelves[&"mi"].level == 2, "baris dan rak harus ikut berubah")
	check(not row.button.affordable, "uang habis")
	check("jadi" in row.change_text() and "Rp" in row.change_text(), row.change_text())
	await _finish(main)


func test_milestones_come_from_the_rules() -> void:
	var main := await _new_game()
	var row: UpgradeRow = main.list.rows[&"mi"]
	check(row.milestone_text() == "Tk 10: harga 2x", row.milestone_text())
	main.shop.levels[&"mi"] = 10
	main.refresh()
	check(row.milestone_text() == "Tk 25: harga 2x", row.milestone_text())
	main.shop.levels[&"mi"] = main.shop.max_level(&"mi")
	main.refresh()
	check(row.button.price == "" and row.button.note == "Naik kelas\ndulu", "batas kelas harus dijelaskan: %s" % row.button.note)
	await _finish(main)


func test_hold_buys_until_money_or_finger_runs_out() -> void:
	var main := await _new_game()
	var button: BuyButton = main.list.rows[&"mi"].button
	give_money(main.shop, 700000)
	main.refresh()
	button.button_down.emit()
	button._process(0.2)
	check(main.shop.levels[&"mi"] == 1, "tahan sebentar belum membeli")
	for i in 100:
		button._process(0.05)
	var level: int = main.shop.levels[&"mi"]
	check(level > 3 and not main.shop.can_buy(&"mi"), "harus membeli sampai uang habis, tingkat %d" % level)
	give_money(main.shop, 100000000)
	main.refresh()
	for i in 20:
		button._process(0.05)
	check(main.shop.levels[&"mi"] == level, "berhenti karena uang habis harus menunggu tekanan baru")
	button.pressed.emit()
	check(main.shop.levels[&"mi"] == level, "melepas jari setelah menahan tidak membeli lagi")
	button.button_down.emit()
	for i in 12:
		button._process(0.05)
	button.button_up.emit()
	level = main.shop.levels[&"mi"]
	for i in 20:
		button._process(0.05)
	check(main.shop.levels[&"mi"] == level, "jari diangkat harus menghentikan pembelian")
	await _finish(main)


func test_tab_marks() -> void:
	var main := await _new_game()
	check(not main.list.tabs[0].marked and not main.list.tabs[1].marked, "belum ada yang terjangkau")
	for ids: Array in [Balance.GOODS.keys(), Balance.UPGRADES.keys()]:
		var cheapest: int = ids.map(main.shop.cost).min()
		for amount in [cheapest - 1, cheapest]:
			give_money(main.shop, amount)
			main.refresh()
			check(main.list.tabs[0].marked == Balance.GOODS.keys().any(main.shop.can_buy), "tanda Barang salah untuk %d" % amount)
			check(main.list.tabs[1].marked == Balance.UPGRADES.keys().any(main.shop.can_buy), "tanda Toko salah untuk %d" % amount)
	check(not main.list.tabs[2].marked, "Kelas belum boleh ditandai")
	_ready_for_class(main)
	check(main.list.tabs[2].marked, "Kelas harus ditandai")
	await _finish(main)


func test_class_upgrade() -> void:
	var main := await _new_game()
	await _open_sheet(main)
	main.list.show_tab(2)
	check(_has_text(main, "Toko Kelontong") and _has_text(main, Format.rupiah(main.shop.class_cost())), "kelas berikutnya dan syarat harus tampil")
	check(not main.list.class_view.button.affordable, "belum boleh naik kelas")
	main.list.class_view.button.pressed.emit()
	check(main.shop.shop_class == 0, "syarat belum terpenuhi")
	_ready_for_class(main)
	main.list.class_view.button.pressed.emit()
	check(main.shop.shop_class == 1 and main.scene.style_class() == 1, "kelas harus naik dan toko berubah")
	check(main.scene.is_celebrating(), "harus ada perayaan")
	check(not main.sheet.is_open, "panel harus menutup supaya perayaan terlihat")
	_run(main, 0.1)
	main.shop.shop_class = 3
	main.refresh()
	await _open_sheet(main)
	check(_has_text(main.list, "tertinggi"), "kelas tertinggi harus dijelaskan")
	await _finish(main)


func test_offline_dialog() -> void:
	var main := await _new_game()
	_give_staff(main)
	await _close(main)
	now += 3 * 3600
	main = await _open_app()
	var money: int = main.shop.money
	var amount: int = main.shop.offline_income(3 * 3600)
	check(main.dialog.visible and _has_text(main.dialog, "3 jam") and _has_text(main.dialog, Format.rupiah(amount)),
			"jumlah dan waktu harus tampil")
	_run(main, 1.0)
	check(main.shop.money == money, "permainan menunggu sampai uang diambil")
	main._save_now()
	check(_saved().saved_at == now - 3 * 3600, "uang yang belum diambil tidak boleh hilang jika aplikasi ditutup")
	main.dialog.confirm()
	check(main.shop.money == money + amount, "uang harus ditambahkan sekali")
	check(_saved().saved_at == now and _saved().shop.money == main.shop.money, "harus langsung tersimpan")
	await _finish(main)


func test_long_absence_mentions_the_limit() -> void:
	var main := await _new_game()
	_give_staff(main)
	await _close(main)
	now += 9 * 3600
	main = await _open_app()
	check(_has_text(main.dialog, "9 jam") and _has_text(main.dialog, "4 jam"), "batas 4 jam harus dijelaskan")
	# Tombol kembali juga mengambil uangnya.
	var money: int = main.shop.money
	main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(main.shop.money > money and not main.dialog.visible, "tombol kembali tidak boleh membuang uang")
	await _finish(main)


func test_short_absence_is_silent() -> void:
	var main := await _new_game()
	_give_staff(main)
	await _close(main)
	now += 20
	main = await _open_app()
	check(not main.dialog.visible, "sebentar pergi tidak perlu dialog")
	check(main.shop.money > 0, "jumlah kecil tetap ditambahkan")
	await _finish(main)


func test_no_dialog_without_income_or_when_clock_goes_back() -> void:
	var main := await _new_game()
	give_money(main.shop, 777)
	main._save_now()
	await _close(main)
	now += 7200
	main = await _open_app()
	check(not main.dialog.visible and main.shop.money == 777, "tanpa karyawan tidak ada dialog")
	_give_staff(main)
	var money: int = main.shop.money
	await _close(main)
	now -= 500000
	main = await _open_app()
	check(not main.dialog.visible and main.shop.money == money, "jam mundur tidak mengubah uang")
	await _finish(main)


func test_background_saves_and_pays_on_return() -> void:
	var main := await _new_game()
	main.shop.levels[&"karyawan"] = 5
	main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	check(_saved().status == &"ok" and _saved().saved_at == now, "harus tersimpan di latar belakang")
	var before: Dictionary = main.shop.to_dict()
	_run(main, 2.0)
	check(main.shop.to_dict() == before, "waktu tidak boleh berjalan di latar belakang")
	now += 3600
	main._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(main.dialog.visible, "kembali setelah lama harus memberi penghasilan")
	main.dialog.confirm()
	_run(main, 1.0)
	check(main.shop.money > 0, "permainan harus berjalan lagi")
	await _finish(main)


func test_saving_every_ten_seconds_and_after_buying() -> void:
	var main := await _new_game()
	now += 1
	_run(main, 8.0)
	check(_saved().get("saved_at", 0) != now, "belum waktunya menyimpan")
	_run(main, 3.0)
	check(_saved().saved_at == now, "harus tersimpan setiap 10 detik")
	_run(main, 3.0)
	give_money(main.shop, 1000000)
	now += 1
	main.list.buy(&"mi")
	_run(main, 0.1)
	check(_saved().saved_at == now, "pembelian harus tersimpan")
	var saves: int = main.saves
	for i in 40:
		main.list.buy(&"mi")
		main._process(0.05)
	check(main.saves - saves <= 1, "membeli cepat menyimpan %d kali dalam 2 detik" % (main.saves - saves))
	_run(main, 3.0)
	check(_saved().shop.levels[&"mi"] == main.shop.levels[&"mi"], "pembelian terakhir harus ikut tersimpan")
	await _finish(main)


func test_holding_saves_when_it_ends() -> void:
	var main := await _new_game()
	main.shop.shop_class = 3
	give_money(main.shop, 9000000000000)
	_run(main, 4.0)
	var button: BuyButton = main.list.rows[&"mi"].button
	var saves: int = main.saves
	button.button_down.emit()
	for i in 100:
		button._process(0.05)
		main._process(0.05)
	check(main.shop.levels[&"mi"] > 20 and main.saves == saves, "menahan 5 detik menyimpan %d kali" % (main.saves - saves))
	button.button_up.emit()
	_run(main, 0.1)
	check(main.saves == saves + 1, "melepas harus menyimpan sekali")
	await _finish(main)


func test_corrupt_save_is_kept() -> void:
	_clean()
	_write(save_file(), "{ rusak")
	_write(SaveStore.backup_path(save_file()), "{ juga")
	var main := await _open_app()
	check(main.shop != null and main.notice.visible and _has_text(main, "rusak"), "pemain harus diberi tahu dan tetap bermain")
	main._save_now()
	check(_saved().status == &"ok", "permainan baru harus tersimpan")
	var kept := []
	for file in _leftovers():
		kept.append(FileAccess.get_file_as_string("user://" + file))
	check("{ rusak" in kept and "{ juga" in kept, "berkas rusak tidak boleh dihapus")
	await _finish(main)


## Simpanan utama rusak: lanjut dari cadangan, dengan uang luring dihitung dari waktu cadangan itu.
func test_backup_continues_the_game_once() -> void:
	for damage: String in ["hilang", "", "{ rusak"]:
		var main := await _new_game()
		main.shop.levels[&"karyawan"] = 5
		main._save_now()
		now += 10
		main._save_now()
		await _close(main)
		if damage == "hilang":
			DirAccess.remove_absolute(save_file())
		else:
			_write(save_file(), damage)
		now += 3590
		main = await _open_app()
		check(main.shop.levels[&"karyawan"] == 5, "harus lanjut dari cadangan saat '%s'" % damage)
		check(main.notice.visible and _has_text(main.notice, "cadangan"), "pemain harus diberi tahu")
		var amount: int = main.shop.offline_income(3600)
		var before: int = main.shop.money
		main.dialog.confirm()
		check(main.shop.money == before + amount, "penghasilan dihitung dari waktu cadangan")
		var money: int = main.shop.money
		await _close(main)
		main = await _open_app()
		check(main.shop.money == money and not main.dialog.visible, "penghasilan tidak boleh dihitung dua kali")
		# Rusak lagi tepat setelah diambil: cadangan lama belum memuat uang itu, dan tetap hanya satu kali.
		await _close(main)
		_write(save_file(), "{ rusak")
		main = await _open_app()
		if main.dialog.visible:
			main.dialog.confirm()
		check(main.shop.money <= money, "uang luring bertambah dua kali")
		await _finish(main)


func test_reset_cannot_be_undone_by_the_backup() -> void:
	var main := await _new_game()
	main.shop.levels[&"mi"] = 9
	for i in 3:
		main._save_now()
	main._reset()
	await _close(main)
	_write(save_file(), "{ rusak")
	main = await _open_app()
	check(main.shop.levels[&"mi"] == 1, "permainan lama tidak boleh kembali")
	await _finish(main)


func test_unwritable_save_is_reported_without_blocking() -> void:
	_clean()
	var main := await _open_app(BROKEN_SAVE)
	main._save_now()
	check(main.notice.visible, "gagal menyimpan harus diberitahukan")
	main._on_scene_tapped(Vector2(300, 300))
	check(main.shop.customers.size() == 1, "permainan harus tetap jalan")
	_press(main, "Tutup")
	main._save_now()
	check(not main.notice.visible, "pemberitahuan yang ditutup tidak muncul terus")
	await _finish(main)


func test_reset_needs_confirmation() -> void:
	var main := await _new_game()
	give_money(main.shop, 5000000)
	main.shop.levels[&"mi"] = 9
	main._save_now()
	main.header.settings.pressed.emit()
	await _wait(0.4)
	_press(main, "Mulai dari awal")
	check(main.dialog.visible and main.shop.levels[&"mi"] == 9, "harus bertanya dulu")
	main.dialog.cancel()
	check(main.shop.money == 5000000, "batal tidak mengubah apa pun")
	main.header.settings.pressed.emit()
	main.dialog.confirm()
	main.dialog.confirm()
	check(main.shop.money == 0 and main.shop.levels[&"mi"] == 1, "harus mulai dari awal")
	check(_saved().shop.levels[&"mi"] == 1 and main.scene.shelves[&"mi"].level == 1, "simpanan dan toko harus ikut baru")
	await _finish(main)


func test_back_button() -> void:
	var main := await _new_game()
	give_money(main.shop, 4321)
	now += 5
	main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(main.dialog.visible and _saved().shop.money == 4321, "harus menyimpan lalu bertanya")
	main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not main.dialog.visible, "tombol kembali kedua menutup dialog")
	await _finish(main)


func test_guidance() -> void:
	var main := await _new_game()
	await _follow_guidance(main)
	await _close(main)
	main = await _open_app()
	main.shop.customers.clear()
	_run(main, 0.2)
	check(main.hint_text() == "", "petunjuk tidak boleh diulang")
	main._reset()
	_run(main, 0.2)
	await _follow_guidance(main)
	await _finish(main)


func _follow_guidance(main: Control) -> void:
	_run(main, 0.2)
	check("Ketuk toko" in main.hint_text(), "petunjuk pertama: %s" % main.hint_text())
	var center: Vector2 = main.scene.get_global_rect().get_center()
	for i in 3:
		_touch(0, center, true)
		_touch(0, center, false)
	check(main.shop.customers.size() == 3, "petunjuk tidak boleh menahan ketukan")
	_run(main, 0.1)
	check(main.hint_text() == "", "petunjuk ketuk harus hilang")
	give_money(main.shop, main.shop.cost(&"mi"))
	await tree.process_frame
	_run(main, 0.2)
	check("Upgrade" in main.hint_text(), "petunjuk membuka panel harus muncul: %s" % main.hint_text())
	await _open_sheet(main)
	_run(main, 0.1)
	check("membeli" in main.hint_text(), "petunjuk beli harus muncul: %s" % main.hint_text())
	main.list.buy(&"mi")
	_run(main, 0.1)
	check(main.hint_text() == "", "petunjuk beli harus hilang")
	main.sheet.close()
	await _wait(0.4)
	fill_rush(main.shop)
	_run(main, 0.2)
	check("Ramai" in main.hint_text(), "petunjuk Mode Ramai harus muncul")
	main.rush_button.pressed.emit()
	_run(main, 0.1)
	check(main.hint_text() == "" and main.scene.rush, "petunjuk hilang dan Mode Ramai mulai")


## Yang ditunjuk selalu tombol beli yang terlihat, atau tab lain yang tertutup.
func test_buying_hint_points_at_a_visible_button() -> void:
	var before := tree.root.size
	for tall in [1080, 1280, 1600]:
		tree.root.size = Vector2i(720, tall)
		var main := await _new_game()
		main._taps = 3
		await _open_sheet(main)
		for amount in [60000, 80000, 150000]:
			give_money(main.shop, amount)
			_run(main, 0.2)
			var offer: Control = main.list.first_offer()
			check(offer is BuyButton and offer.affordable, "%d, Rp %d: petunjuk menunjuk %s" % [tall, amount, offer])
			check(main.list.scroll.get_global_rect().grow(1.0).encloses(offer.get_global_rect()), "%d: tombol harus terlihat utuh" % tall)
			main.shop.customers.clear()
		check(main.hint_text() != "", "%d: petunjuk beli harus muncul" % tall)
		await _finish(main)
	tree.root.size = before


func test_four_whole_rows_fit() -> void:
	var before := tree.root.size
	tree.root.size = Vector2i(720, 1280)
	var main := await _new_game()
	await _open_sheet(main)
	for tab in 2:
		main.list.show_tab(tab)
		await _wait(0.1)
		var whole := 0
		for id: StringName in main.list.rows:
			whole += int(_row_visible(main, id))
		check(whole >= 4, "tab %d hanya memuat %d baris utuh" % [tab, whole])
	await _finish(main)
	tree.root.size = before


func _row_visible(main: Control, id: StringName) -> bool:
	var row: Control = main.list.rows[id]
	return row.is_visible_in_tree() and main.list.scroll.get_global_rect().grow(1.0).encloses(row.get_global_rect())


## Pesan dan tanda hanya selama toko benar-benar penuh.
func test_full_message_ends_with_the_crowd() -> void:
	var main := await _new_game()
	fill_shop(main.shop)
	main._on_scene_tapped(Vector2(300, 300))
	check(main.list.advised != &"", "contoh harus disarankan")
	_run(main, 8.0)
	for i in 8:
		main.scene._process(0.05)
	check(not main.shop.is_full() and main.list.advised == &"" and not main.list.tabs[1].advised, "tanda harus hilang saat toko lengang")
	check(main.scene.full_text() == "", "pesan harus hilang")
	await _finish(main)


func test_full_shop_names_what_the_class_still_needs() -> void:
	var main := await _new_game()
	for id: StringName in Balance.UPGRADES:
		main.shop.levels[id] = main.shop.max_level(id)
	main.shop.levels[&"karyawan"] = 5
	main.shop.levels[&"mi"] = 22
	main.shop.levels[&"air"] = 19
	fill_shop(main.shop)
	main.shop.money = 0
	main._on_scene_tapped(Vector2(300, 300))
	check("Air mineral" in main.scene.full_text() and "20" in main.scene.full_text(), "syarat yang kurang: %s" % main.scene.full_text())
	main.shop.levels[&"air"] = 20
	main._on_scene_tapped(Vector2(300, 300))
	check(not "Saatnya" in main.scene.full_text(), "uang belum cukup: %s" % main.scene.full_text())
	give_money(main.shop, main.shop.class_cost())
	main._on_scene_tapped(Vector2(300, 300))
	check("Saatnya naik kelas" in main.scene.full_text(), main.scene.full_text())
	await _finish(main)


## Angka "jadi" sama dengan nilai setelah benar-benar dibeli.
func test_promised_value_is_the_next_value() -> void:
	var main := await _new_game()
	give_money(main.shop, 1000000000000)
	for id: StringName in main.list.rows:
		var row: UpgradeRow = main.list.rows[id]
		if not main.shop.is_unlocked(id):
			main.shop.buy(id)
		for i in 2:
			row.refresh(main.shop)
			if not "jadi" in row.change_text():
				break
			var promised := row.change_text().get_slice(" jadi ", 1)
			main.shop.buy(id)
			row.refresh(main.shop)
			check(row.change_text().begins_with(promised.get_slice(" ", 0).get_slice("/", 0)), "%s menjanjikan %s, menjadi %s" % [id, promised, row.change_text()])
	await _finish(main)


func test_cashier_speed_is_per_till() -> void:
	var main := await _new_game()
	main.list.show_tab(1)
	check("per kasir" in main.list.rows[&"kasir"].change_text(), main.list.rows[&"kasir"].change_text())
	await _finish(main)


func test_maximum_is_centred() -> void:
	# Baris yang sudah maksimal sejak permainan dibuka belum pernah menampilkan harga.
	var main := await _new_game()
	main.shop.levels[&"mi"] = main.shop.max_level(&"mi")
	main._save_now()
	await _close(main)
	main = await _open_app()
	await _open_sheet(main)
	var button: BuyButton = main.list.rows[&"mi"].button
	check(absf(_middle(button._note_label).y - _middle(button).y) < 2.0, "tulisan harus di tengah tombol")
	await _finish(main)


func test_frame_rate_is_capped() -> void:
	check(ProjectSettings.get_setting("application/run/max_fps") == 60, "batas 60 fps")


func test_long_frame_does_not_leap() -> void:
	var main := await _new_game()
	main.shop.levels[&"karyawan"] = 10
	main._process(60.0)
	check(main.shop.customers.size() <= 2, "satu frame panjang mendatangkan %d pembeli" % main.shop.customers.size())
	await _finish(main)


func test_rows_are_quiet_when_nothing_changes() -> void:
	var main := await _new_game()
	main.refresh()
	var before: int = main.list.changes
	for i in 20:
		main.refresh()
	check(main.list.changes == before, "baris ditulis ulang %d kali tanpa perubahan" % (main.list.changes - before))
	await _finish(main)


func test_text_contrast() -> void:
	for pair: Array in ShopTheme.TEXT_PAIRS:
		check(_contrast(pair[0], pair[1]) >= 4.5, "kontras %s pada %s hanya %.1f" % [
				pair[0].to_html(false), pair[1].to_html(false), _contrast(pair[0], pair[1])])


func _give_staff(main: Control) -> void:
	main.shop.levels[&"karyawan"] = 5
	main._save_now()


func _ready_for_class(main: Control) -> void:
	ready_for_class(main.shop)
	main.refresh()


## Tulisan tombol Upgrade tidak pernah terpotong, juga dengan angka terbesar.
func test_button_words_fit() -> void:
	var main := await _new_game()
	for index in Balance.CLASSES.size() - 1:
		main.shop.shop_class = index
		for goal: Dictionary in [{}, {"kind": &"kelas", "id": &"", "level": index + 1, "from": 0}]:
			for money in [0, 1, 999999]:
				main.shop.money = money
				main.refresh()
				main.show_goal(goal)
				await tree.process_frame
				for label: Label in main.upgrade_button.find_children("*", "Label", true, false):
					_check_fits(label)
	for button: Button in [main.upgrade_button, main.rush_button]:
		for part: Control in button.find_children("*", "Control", true, false):
			check(button.get_global_rect().grow(1.0).encloses(part.get_global_rect()), "isi tombol keluar: %s" % part)
	await _finish(main)


func _check_fits(label: Label) -> void:
	var wide := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
	check(label.text.contains("\n") or wide <= label.size.x + 1.0, "terpotong: %s (%.0f dari %.0f)" % [label.text, wide, label.size.x])


## Tulisan terpanjang di setiap baris tidak boleh melebarkan daftar melewati layar.
func test_longest_rows_fit() -> void:
	var before := tree.root.size
	tree.root.size = Vector2i(720, 1280)
	var main := await _new_game()
	await _open_sheet(main)
	for level in [8, 88, 148, 188]:
		main.shop.shop_class = 3
		for id: StringName in main.shop.levels:
			main.shop.levels[id] = mini(level, main.shop.max_level(id) - 1)
		for tab in 2:
			main.list.show_tab(tab)
			await _wait(0.05)
			check(main.sheet.panel.get_combined_minimum_size().x <= 720.0, "tingkat %d, tab %d butuh lebar %.0f" % [level, tab, main.sheet.panel.get_combined_minimum_size().x])
			for id: StringName in main.list.rows:
				if main.list.rows[id].is_visible_in_tree():
					for label: Label in main.list.rows[id].find_children("*", "Label", true, false):
						_check_fits(label)
	await _finish(main)
	tree.root.size = before
