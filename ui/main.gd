extends Control
## Satu-satunya layar: waktu nyata, ketukan, belanja, simpanan, dan perilaku Android.

const TICK := 1.0 / Balance.TICKS_PER_SECOND
## Frame yang lebih lama dari ini dipotong supaya permainan tidak melompat.
const MAX_FRAME := 0.25
const SAVE_EVERY := 10.0
## Jeda simpanan karena pembelian, supaya menahan tombol tidak menulis terus-menerus.
const SAVE_GAP := 3.0
## Pergi kurang dari ini tidak perlu dialog.
const SHORT_ABSENCE := 60
## Tujuan dihitung ulang sejarang ini, atau segera setelah tercapai.
const GOAL_EVERY := 1.0
## Ketukan per detik dirata-ratakan selama ini, dan tidak pernah dianggap kurang dari satu,
## supaya tujuan tidak berganti hanya karena pemain berhenti sebentar.
const TAP_MEMORY := 20.0
const USUAL_TAPS := 4.0
## Saran toko penuh dihapus setelah toko lengang selama ini.
const FULL_GRACE := 1.0
const REMEDIES := {&"promosi": [&"promosi", &"karyawan"], &"kasir": [&"kasir", &"meja"], &"perluasan": [&"perluasan"]}
## Ketukan sampai petunjuk pertama hilang.
const TAPS_TO_LEARN := 3

## Test mengganti ketiganya sebelum node masuk ke tree.
var save_path := SaveStore.DEFAULT_PATH
var hints_path := Hints.DEFAULT_PATH
var clock := func() -> int: return int(Time.get_unix_time_from_system())
var shop: Shop
var header := Header.new()
var scene := ShopScene.new()
var upgrade_button := UpgradeButton.new()
var rush_button := RushButton.new()
var list := UpgradeList.new()
var sheet := UpgradeSheet.new(list)
var dialog := ShopDialog.new()
var notice: PanelContainer
## Banyaknya simpanan yang dicoba.
var saves := 0
## Tujuan yang sedang ditampilkan; lihat Goal.
var goal := {}

var _hints: Hints
var _hint := HintBubble.new()
var _hint_id := &""
var _taps := 0
var _time := 0.0
var _goal_wait := 0.0
var _tap_rate := USUAL_TAPS
var _roomy := 0.0
var _save_wait := SAVE_EVERY
var _buy_wait := 0.0
var _unsaved_purchase := false
var _in_background := false
## Waktu pergi yang uangnya belum diambil; -1 jika tidak ada.
var _away_since := -1
var _save_failed := false
var _notice_closed := false
## Mati jika berkas rusak tidak bisa dipindahkan, supaya tidak tertimpa.
var _can_save := true
var _awning := Awning.new()
var _safe := MarginContainer.new()
var _notice_text := Parts.label("", "", true)


func _ready() -> void:
	theme = ShopTheme.build()
	_hints = Hints.new(hints_path)
	_build()
	get_viewport().size_changed.connect(_fit_screen)
	_fit_screen()
	_load()


func _build() -> void:
	var paper := ColorRect.new()
	paper.color = ShopTheme.PAPER
	paper.set_anchors_preset(PRESET_FULL_RECT)
	_awning.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_safe.set_anchors_preset(PRESET_FULL_RECT)
	# Pemberitahuan menempel di atas toko, jauh dari tombol di bawah.
	var stage := MarginContainer.new()
	stage.size_flags_vertical = SIZE_EXPAND_FILL
	stage.add_child(scene)
	_safe.add_child(Parts.column(0, [header, stage, Parts.panel("Dock", Parts.row(12, [upgrade_button, rush_button]))]))
	notice = Parts.panel("Note", Parts.row(12, [_notice_text, Parts.button("Tutup", "", _close_notice)]))
	notice.size_flags_vertical = SIZE_SHRINK_BEGIN
	notice.hide()
	stage.add_child(notice)
	_hint.set_anchors_preset(PRESET_FULL_RECT)
	for node: Control in [paper, _safe, _awning, sheet, _hint, dialog]:
		add_child(node)
	scene.tapped.connect(_on_scene_tapped)
	upgrade_button.pressed.connect(_on_upgrade_pressed)
	rush_button.pressed.connect(_on_rush_pressed)
	dialog.opened.connect(_on_dialog_opened)
	list.bought.connect(_on_bought)
	list.class_changed.connect(_on_class_changed)
	header.settings.pressed.connect(_on_settings)


func _process(delta: float) -> void:
	if shop == null or _in_background:
		return
	delta = minf(delta, MAX_FRAME)
	if not dialog.visible:
		_time += delta
		var steps := 0
		while _time >= TICK:
			_time -= TICK
			shop.step()
			steps += 1
		if steps > 0:
			scene.sync()
			refresh(steps * TICK)
		_choose_goal(delta)
		_end_advice(delta)
		_save_in_time(delta)
	_guide(delta)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_leave()
		NOTIFICATION_APPLICATION_RESUMED:
			_come_back()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_on_back()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_save_now()


## Menulis ulang hanya yang berubah.
func refresh(delta := 0.0) -> void:
	header.refresh(shop, delta)
	rush_button.refresh(shop)
	list.refresh()
	upgrade_button.refresh(list.affordable)


# --- Permainan ---

func _on_scene_tapped(at: Vector2) -> void:
	var arrived := shop.tap()
	_taps += 1
	_tap_rate += 1.0 / TAP_MEMORY
	scene.show_tap(at, arrived)
	if arrived > 0:
		scene.sync()
	elif shop.is_full():
		_suggest()


## Pesan toko penuh dan penunjuk ke peningkatan yang melonggarkannya.
func _suggest() -> void:
	var best := _remedy(shop.bottleneck())
	list.advise(best)
	list.refresh()
	if best != &"":
		scene.show_full("Toko penuh! Tambah meja kasir" if best == &"meja" else "Toko penuh! Naikkan %s" % Balance.UPGRADES[best].name)
	else:
		scene.show_full("Toko penuh! %s" % _class_advice())


## Semua peningkatan yang melonggarkan toko sudah maksimal, jadi jalan keluarnya kelas baru.
func _class_advice() -> String:
	if shop.class_cost() < 0:
		return "Tunggu sebentar"
	if shop.can_upgrade_class():
		return "Saatnya naik kelas"
	for need in shop.class_requirements():
		if need.have < need.needed:
			return "Untuk naik kelas: %s Tk %d" % [(Balance.GOODS if Balance.GOODS.has(need.id) else Balance.UPGRADES)[need.id].name, need.needed]
	return "Kumpulkan uang untuk naik kelas"


## Pesan dan tanda hanya berlaku selama toko benar-benar penuh.
func _end_advice(delta: float) -> void:
	_roomy = 0.0 if shop.is_full() else _roomy + delta
	if _roomy >= FULL_GRACE:
		if list.advised != &"":
			list.advise(&"")
			list.refresh()
		if scene.full_text() != "":
			scene.end_full()


# --- Tujuan berikutnya ---

func _choose_goal(delta: float) -> void:
	_tap_rate = maxf(0.0, _tap_rate * (1.0 - delta / TAP_MEMORY))
	_goal_wait -= delta
	if _goal_wait > 0.0 and (goal.is_empty() or Goal.is_pending(shop, goal)):
		return
	_goal_wait = GOAL_EVERY
	var next := Goal.choose(shop, clampf(_tap_rate, 1.0, Balance.MAX_TAPS_PER_SECOND), goal)
	if next != goal:
		show_goal(next)


func show_goal(next: Dictionary) -> void:
	goal = next
	upgrade_button.show_goal(goal)
	list.suggest(goal.get("id", &""))


## Panel terbuka tepat di langkah yang disarankan.
func _on_upgrade_pressed() -> void:
	sheet.open()
	if list.advised != &"":
		list.open(list.advised)
	elif not goal.is_empty():
		list.open(&"kelas" if goal.kind == &"kelas" else goal.id)


## Peningkatan termurah yang mengatasi `limit`; kosong jika semuanya sudah maksimal.
func _remedy(limit: StringName) -> StringName:
	var best := &""
	for id: StringName in REMEDIES[limit]:
		if shop.cost(id) >= 0 and (best == &"" or shop.cost(id) < shop.cost(best)):
			best = id
	return best


func _on_rush_pressed() -> void:
	if not shop.start_rush():
		if shop.rush_left <= 0.0:
			rush_button.refuse()
		return
	_hints.mark(&"ramai")
	scene.sync()
	refresh()


func _on_bought(id: StringName) -> void:
	_hints.mark(&"beli")
	scene.show_purchase(id, "%s Tk %d" % [(Balance.GOODS if Balance.GOODS.has(id) else Balance.UPGRADES)[id].name, shop.levels[id]])
	refresh()
	_unsaved_purchase = true


## Panel ditutup supaya toko baru dan perayaannya terlihat.
func _on_class_changed() -> void:
	sheet.close()
	scene.sync()
	refresh()
	_unsaved_purchase = true


# --- Petunjuk ---

func hint_text() -> String:
	return _hint.words()


## Paling banyak satu petunjuk, dan tidak pernah menahan permainan.
func _guide(delta: float) -> void:
	if _taps >= TAPS_TO_LEARN:
		_hints.mark(&"ketuk")
	var target := Rect2()
	var id := &""
	if not dialog.visible:
		if not _hints.is_seen(&"ketuk"):
			id = &"ketuk"
			var place := scene.get_global_rect()
			target = Rect2(place.position + place.size * Vector2(0.5, 0.62) - Vector2(56, 56), Vector2(112, 112))
		elif not sheet.visible and not _hints.is_seen(&"ramai") and shop.rush_meter >= 1.0:
			id = &"ramai"
			target = rush_button.get_global_rect().grow(-10.0)
		elif not _hints.is_seen(&"beli"):
			var offer := list.first_offer()
			if sheet.visible and offer != null and not list.locked:
				id = &"beli"
				target = offer.get_global_rect()
			elif not sheet.visible and list.affordable > 0:
				id = &"buka"
				target = upgrade_button.get_global_rect().grow(-10.0)
	if _hint_id != id:
		_hint_id = id
		if id == &"":
			_hint.hide()
		else:
			_hint.say(Hints.WORDS[id], id == &"ketuk")
	if id != &"":
		_hint.point_at(target, delta)


# --- Pergi dan kembali ---

func _leave() -> void:
	if shop == null or _in_background:
		return
	_save_now()
	if _away_since < 0:
		_away_since = clock.call()
	_in_background = true


func _come_back() -> void:
	if not _in_background:
		return
	_in_background = false
	_fit_screen()
	_welcome(_away_since)


## Penghasilan selama pergi. Jam yang mundur tidak memberi dan tidak mengambil apa pun.
func _welcome(since: int) -> void:
	_away_since = -1
	var seconds: int = clock.call() - since
	var amount := shop.offline_income(seconds) if seconds > 0 else 0
	if amount <= 0:
		return
	if seconds < SHORT_ABSENCE:
		shop.collect_offline(seconds)
		refresh()
		return
	_away_since = since
	var text := "Kamu pergi selama %s. Karyawanmu tetap menjaga toko." % Format.duration(seconds)
	if seconds > Balance.OFFLINE_MAX_SECONDS:
		text += " Yang dihitung paling lama %s." % Format.duration(Balance.OFFLINE_MAX_SECONDS)
	dialog.ask("Selamat datang lagi!", text, "Ambil", _collect.bind(seconds), false, "", false, "+" + Format.rupiah(amount))


func _collect(seconds: int) -> void:
	_away_since = -1
	shop.collect_offline(seconds)
	refresh()
	_save_now()


# --- Simpanan ---

func _load() -> void:
	var saved := SaveStore.load_latest(save_path)
	if saved.status == &"ok":
		if saved.from_backup:
			SaveStore.set_aside(save_path)
			_say_notice("Simpanan terakhir tidak bisa dibuka, jadi permainan dilanjutkan dari cadangan.")
		_play(saved.shop)
		_welcome(saved.saved_at)
		return
	_play(Shop.start(randi()))
	if saved.status == &"rusak":
		for path: String in [save_path, SaveStore.backup_path(save_path)]:
			if FileAccess.file_exists(path):
				_can_save = SaveStore.set_aside(path) and _can_save
		_say_notice("Simpanan lama rusak, jadi toko dimulai dari awal. Berkas lamanya tetap disimpan." if _can_save
				else "Simpanan lama rusak dan tidak bisa dipindahkan. Permainan ini tidak akan tersimpan.")


func _play(next: Shop) -> void:
	shop = next
	_time = 0.0
	_tap_rate = USUAL_TAPS
	scene.setup(shop)
	list.setup(shop)
	upgrade_button.setup(shop)
	show_goal(Goal.choose(shop, _tap_rate))
	refresh()


func _save_in_time(delta: float) -> void:
	_save_wait -= delta
	_buy_wait -= delta
	# Selama tombol beli ditahan, simpanan menunggu sampai dilepas.
	if _save_wait <= 0.0 or (_unsaved_purchase and _buy_wait <= 0.0 and not list.is_holding()):
		_save_now()


func _on_dialog_opened() -> void:
	if _unsaved_purchase:
		_save_now()


func _save_now() -> bool:
	if shop == null:
		return false
	saves += 1
	_save_wait = SAVE_EVERY
	_buy_wait = SAVE_GAP
	_unsaved_purchase = false
	# Uang yang belum diambil tetap terhitung sejak waktu pergi yang lama.
	var stamp: int = _away_since if _away_since >= 0 else clock.call()
	var done := _can_save and SaveStore.save(shop, stamp, save_path)
	if done and _save_failed:
		_save_failed = false
		_notice_closed = false
		notice.hide()
	elif not done and _can_save and not _notice_closed:
		_save_failed = true
		_say_notice("Permainan gagal disimpan. Kamu tetap bisa bermain, tetapi kemajuan baru hilang jika aplikasi ditutup.")
	return done


func _say_notice(text: String) -> void:
	_notice_text.text = text
	notice.show()


func _close_notice() -> void:
	_notice_closed = _save_failed
	notice.hide()


# --- Tombol kembali dan pengaturan ---

func _on_back() -> void:
	if shop == null:
		return
	if dialog.visible:
		dialog.cancel()
		return
	if sheet.is_open:
		sheet.close()
		return
	var text := "Permainanmu sudah tersimpan." if _save_now() else "Permainan gagal disimpan. Kemajuan baru akan hilang."
	dialog.ask("Keluar dari permainan?", text, "Keluar", get_tree().quit, true, "Tetap Bermain")


func _on_settings() -> void:
	dialog.ask("Pengaturan", "Mulai dari awal menghapus semua kemajuanmu.", "Mulai dari awal", _ask_reset, true, "Tutup")


func _ask_reset() -> void:
	dialog.ask("Hapus semua kemajuan?", "Uang %s, semua tingkat, dan kelas %s akan hilang. Ini tidak bisa dibatalkan." % [
			Format.rupiah(shop.money), Balance.CLASSES[shop.shop_class].name], "", _reset, true, "Tidak jadi", true)


## Cadangan ikut dihapus supaya permainan lama tidak bisa kembali.
func _reset() -> void:
	_play(Shop.start(randi()))
	_hints.reset()
	_taps = 0
	list.show_tab(UpgradeList.Tab.GOODS)
	if not SaveStore.erase(save_path):
		# Tidak bisa dihapus: menyimpan dua kali menimpa berkas utama dan cadangan.
		_save_now()
	_save_now()


# --- Ukuran layar ---

## Adegan toko mendapat semua ruang di antara uang dan dua tombol.
func _fit_screen() -> void:
	var view := get_viewport_rect().size
	var margins := SafeArea.current(view)
	var awning_height: int = margins.top + 30
	_awning.offset_bottom = awning_height
	_awning.queue_redraw()
	_safe.add_theme_constant_override("margin_top", awning_height)
	for side in ["left", "right", "bottom"]:
		_safe.add_theme_constant_override("margin_" + side, margins[side])
	# Uang tetap terlihat di atas panel upgrade.
	sheet.offset_top = awning_height + Header.TALL
	sheet.set_bottom_margin(margins.bottom)
