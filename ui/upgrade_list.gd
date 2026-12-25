class_name UpgradeList
extends VBoxContainer
## Tab Barang, Toko, dan Kelas beserta daftar belanjanya.

signal bought(id: StringName)
signal class_changed

enum Tab { GOODS, SHOP, CLASS }

const TITLES := ["Barang", "Toko", "Naik Kelas"]
## Daftar dianggap masih bergerak selama ini setelah perubahan terakhir.
const STILL_AFTER := 0.1

var tabs: Array[TabButton] = []
var rows := {}
var class_view: ClassView
var scroll: ScrollContainer
## Peningkatan yang melonggarkan toko penuh, kosong jika toko tidak penuh.
var advised := &""
## Langkah berikutnya yang paling baik; kalah penting dari `advised`.
var suggested := &""
## Panel sedang bergerak, jadi tekanan belum boleh membeli.
var locked := false
## Barang dan peningkatan yang uangnya cukup.
var affordable := 0
var tab := Tab.GOODS
## Banyaknya baris yang pernah ditulis ulang.
var changes := 0

var _shop: Shop
var _pages: Array[Control] = []
## Baris terakhir yang diminta untuk diperlihatkan.
var _wanted: Control
var _last_scroll := 0
var _still := STILL_AFTER


func _init() -> void:
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 0)
	var bar := Parts.row(8)
	for i in TITLES.size():
		var button := TabButton.new(TITLES[i])
		button.pressed.connect(show_tab.bind(i))
		tabs.append(button)
		bar.add_child(button)
	for table: Dictionary in [Balance.GOODS, Balance.UPGRADES]:
		var page := Parts.column(10)
		for id: StringName in table:
			rows[id] = UpgradeRow.new(id, buy)
			page.add_child(rows[id])
			rows[id].button.button_down.connect(_on_button_down.bind(rows[id].button))
		_pages.append(page)
	class_view = ClassView.new(upgrade_class)
	class_view.button.button_down.connect(_on_button_down.bind(class_view.button))
	_pages.append(Parts.column(10, [class_view]))
	scroll = Parts.scroll(Parts.column(0, _pages))
	add_child(Parts.panel("TabStrip", bar))
	add_child(scroll)
	show_tab(Tab.GOODS)


func setup(shop: Shop) -> void:
	_shop = shop
	advise(&"")
	refresh()


## Tekanan yang menghentikan daftar yang masih meluncur tidak boleh ikut membeli.
func _process(delta: float) -> void:
	_still += delta
	if _last_scroll != scroll.scroll_vertical:
		_last_scroll = scroll.scroll_vertical
		_still = 0.0


func is_moving() -> bool:
	return _still < STILL_AFTER or _last_scroll != scroll.scroll_vertical


func _on_button_down(button: HoldButton) -> void:
	if locked or is_moving():
		button.stop_hold()


func is_holding() -> bool:
	return rows.values().any(func(row: UpgradeRow) -> bool: return row.button.is_holding())


## Membuka tab berisi `id` (barang, peningkatan, atau &"kelas") dan menggulir ke barisnya.
func open(id: StringName) -> void:
	show_tab(Tab.CLASS if id == &"kelas" else Tab.GOODS if Balance.GOODS.has(id) else Tab.SHOP)
	if rows.has(id):
		_reveal(rows[id])


func show_tab(index: int) -> void:
	var opened := tab != index
	tab = index as Tab
	_wanted = null
	for i in _pages.size():
		_pages[i].visible = i == index
		tabs[i].select(i == index)
	scroll.scroll_vertical = 0
	if _shop != null:
		refresh()
	if opened and advised != &"" and index == Tab.SHOP:
		_reveal(rows[advised])


## Hanya baris yang tampak dan berubah yang ditulis ulang.
func refresh() -> void:
	var can_buy := [false, false]
	affordable = 0
	for id: StringName in rows:
		var page := Tab.GOODS if Balance.GOODS.has(id) else Tab.SHOP
		if _shop.can_buy(id):
			affordable += 1
			can_buy[page] = true
		if page == tab and rows[id].refresh(_shop):
			changes += 1
	if tab == Tab.CLASS and class_view.refresh(_shop):
		changes += 1
	if advised != &"" and _shop.cost(advised) < 0:
		advise(&"")
	tabs[Tab.GOODS].mark(can_buy[0], false)
	tabs[Tab.SHOP].mark(can_buy[1], advised != &"")
	tabs[Tab.CLASS].mark(_shop.can_upgrade_class(), false)


func buy(id: StringName) -> bool:
	if not _shop.buy(id):
		return false
	if id == advised:
		advise(&"")
	bought.emit(id)
	return true


func upgrade_class() -> bool:
	if not _shop.upgrade_class():
		return false
	class_changed.emit()
	return true


## Daftar yang sedang terbuka tidak pernah digulir dari sini, karena barisnya bisa
## bergeser tepat di bawah jari.
func advise(id: StringName) -> void:
	if advised == id:
		return
	advised = id
	_mark_rows()


func suggest(id: StringName) -> void:
	if suggested != id:
		suggested = id
		_mark_rows()


## Paling banyak satu baris bertanda.
func _mark_rows() -> void:
	var best := advised if advised != &"" else suggested
	for id: StringName in rows:
		rows[id].advise(id == best)


## Tombol pertama yang bisa dibeli dan terlihat utuh, atau null.
func first_offer() -> BuyButton:
	var view := scroll.get_global_rect().grow(1.0)
	for id: StringName in rows:
		var button: BuyButton = rows[id].button
		if button.affordable and button.is_visible_in_tree() and view.encloses(button.get_global_rect()):
			return button
	return null


## Menunggu daftar tersusun, karena tab yang baru dibuka belum punya ukuran.
func _reveal(row: Control) -> void:
	_wanted = row
	for i in 2:
		await get_tree().process_frame
	if row.is_visible_in_tree() and _wanted == row:
		scroll.ensure_control_visible(row)
