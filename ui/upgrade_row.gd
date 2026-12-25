class_name UpgradeRow
extends PanelContainer
## Satu baris barang atau peningkatan: ikon, nama, tingkat, manfaat, dan tombol beli.

## Kalimat singkat untuk manfaat setiap peningkatan. %s adalah "sekarang jadi berikutnya".
const BENEFITS := {
	&"kasir": "%s/detik per kasir",
	&"meja": "%s kasir",
	&"promosi": "%s pembeli/ketukan",
	&"karyawan": "%s pembeli/detik",
	&"perluasan": "%s orang muat",
	&"keranjang": "%s kali belanja",
	&"pesta": "%s detik",
	&"penjaga": "%s hasil saat pergi",
}
## Gunanya dalam kata sehari-hari.
const PURPOSES := {
	&"kasir": "Antrean lebih cepat habis",
	&"meja": "Tambah satu kasir lagi",
	&"promosi": "Sekali ketuk, lebih ramai",
	&"karyawan": "Pembeli datang tanpa diketuk",
	&"perluasan": "Toko tidak cepat penuh",
	&"keranjang": "Pembeli belanja lebih banyak",
	&"pesta": "Mode Ramai lebih lama",
	&"penjaga": "Tetap untung saat kamu pergi",
}
const WHOLE: Array[StringName] = [&"meja", &"perluasan"]

var id := &""
var button: BuyButton
var advised := false

var _tag := Parts.label("Saran", "Tag")
var _icon: ShopIcon
var _name := Parts.label("", "Strong")
var _level := Parts.label("", "Level")
var _change := Parts.label("", "Muted")
var _milestone := Parts.label("", "Good")
## Tingkat, kelas, dan mampu atau tidak saat terakhir ditulis.
var _shown := Vector3i(-1, -1, -1)


func _init(what: StringName, buy: Callable) -> void:
	id = what
	theme_type_variation = "Row"
	mouse_filter = MOUSE_FILTER_PASS
	_icon = ShopIcon.new(id, 92.0)
	_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_tag.grow_vertical = GROW_DIRECTION_BEGIN
	_tag.offset_bottom = 4
	_tag.hide()
	_icon.add_child(_tag)
	for label: Label in [_change, _milestone]:
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name.size_flags_horizontal = SIZE_EXPAND_FILL
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name.text = _data().name
	button = BuyButton.new(buy.bind(id))
	button.size_flags_vertical = SIZE_SHRINK_CENTER
	var words := Parts.column(1, [Parts.row(8, [_name, _level]), _change, _milestone])
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = MOUSE_FILTER_PASS
	add_child(Parts.row(14, [_icon, words, button]))


## Mengembalikan true jika ada yang ditulis ulang.
func refresh(shop: Shop) -> bool:
	var level: int = shop.levels[id]
	var can_buy := shop.can_buy(id)
	var now := Vector3i(level, shop.shop_class, int(can_buy))
	if _shown == now:
		return false
	var only_money := _shown.x == now.x and _shown.y == now.y
	_shown = now
	var cost := shop.cost(id)
	var open := shop.is_unlocked(id)
	if cost < 0:
		button.show_offer("Naik kelas\ndulu" if shop.shop_class < Balance.CLASSES.size() - 1 else "Maksimal", "", false)
	else:
		button.show_offer(("Buka" if not open else "Beli") if can_buy else "Uang kurang", Format.rupiah(cost), can_buy)
	if only_money:
		return true
	_level.text = "Tk %d" % level if open else "Terkunci"
	_change.text = _describe(shop, level, cost < 0)
	_milestone.text = _note(shop, level) if open else "Barang baru untuk dijual"
	_icon.modulate.a = 1.0 if open else 0.55
	return true


## Menandai baris yang disarankan, dengan warna dan tulisan.
func advise(value: bool) -> void:
	if advised != value:
		advised = value
		_tag.visible = value
		Parts.set_variation(self, "RowAdvised" if value else "Row")


func level_text() -> String:
	return _level.text


func change_text() -> String:
	return _change.text


func milestone_text() -> String:
	return _milestone.text


func _data() -> Dictionary:
	return Balance.GOODS[id] if Balance.GOODS.has(id) else Balance.UPGRADES[id]


func _describe(shop: Shop, level: int, maxed: bool) -> String:
	if not shop.is_unlocked(id):
		return "Dijual %s" % _value(shop, 1)
	if maxed:
		return _value(shop, level) if Balance.GOODS.has(id) else BENEFITS[id] % _value(shop, level)
	var change := _value(shop, level) + " jadi " + _value(shop, level + 1)
	return change if Balance.GOODS.has(id) else BENEFITS[id] % change


func _value(shop: Shop, level: int) -> String:
	var value := shop.effect(id, level)
	if Balance.GOODS.has(id):
		return Format.rupiah(int(value)).replace(" ", "\u00a0")
	if id in WHOLE:
		return str(roundi(value))
	if id == &"penjaga":
		return "%d%%" % roundi(value * 100.0)
	# Dua angka di belakang koma hanya jika kenaikannya sekecil itu.
	var gain := (shop.effect(id, 1) - shop.effect(id, 0)) * 10.0
	return Format.decimal(value, 1 if is_equal_approx(gain, roundf(gain)) else 2)


func _note(shop: Shop, level: int) -> String:
	return _next_milestone(shop, level) if Balance.GOODS.has(id) else PURPOSES[id]


## Dicari dari aturan: tingkat berikutnya yang melipatgandakan harga.
func _next_milestone(shop: Shop, level: int) -> String:
	for next in range(maxi(2, level + 1), shop.max_level(id) + 1):
		var times := roundi(shop.effect(id, next) / shop.effect(id, next - 1))
		if times >= 2:
			return "Tk %d: harga %dx" % [next, times]
	return ""
