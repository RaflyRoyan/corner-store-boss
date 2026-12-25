class_name ClassView
extends PanelContainer
## Kelas toko berikutnya: rupa, keuntungan, syarat, dan biayanya.

var button: BuyButton

var _preview := ClassPreview.new()
var _title := Parts.label("", "Heading", true)
var _gain := Parts.label("", "Good", true)
var _more := Parts.label("Tingkat maksimal lebih tinggi", "Muted", true)
var _needs := Parts.column(10)
var _rows: Array[Dictionary] = []
var _most := Balance.CLASSES.map(func(data: Dictionary) -> int: return data.needs.size()).max() as int
var _shown: Array = []


func _init(buy: Callable) -> void:
	theme_type_variation = "Card"
	mouse_filter = MOUSE_FILTER_PASS
	button = BuyButton.new(buy)
	button.repeats = false
	for i in _most:
		var need := {"text": Parts.label("", "", true), "count": Parts.label("", "Strong"), "meter": Meter.new(14.0)}
		need.box = Parts.row(12, [need.text, need.meter, need.count])
		need.meter.size_flags_vertical = SIZE_SHRINK_CENTER
		need.meter.size_flags_horizontal = SIZE_SHRINK_END
		need.meter.custom_minimum_size.x = 150
		need.count.custom_minimum_size.x = 96
		need.count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_rows.append(need)
		_needs.add_child(need.box)
	add_child(Parts.column(18, [
		Parts.row(16, [_preview, Parts.column(2, [_title, _gain, _more])]), _needs, button]))


func refresh(shop: Shop) -> bool:
	var needs := shop.class_requirements()
	var ready := shop.can_upgrade_class()
	var now: Array = [shop.shop_class, ready, shop.money >= shop.class_cost()]
	for need in needs:
		now.append(need.have)
	if _shown == now:
		return false
	_shown = now
	var top := shop.class_cost() < 0
	var index := shop.shop_class if top else shop.shop_class + 1
	_preview.show_class(index)
	_title.text = Balance.CLASSES[index].name
	_gain.text = "Kelas tertinggi! Tokomu paling besar di kota." if top else "Semua pendapatan 2x lipat"
	_more.visible = not top
	_needs.visible = not top
	button.visible = not top
	if top:
		return true
	for i in _rows.size():
		var row := _rows[i]
		row.box.visible = i < needs.size()
		if i >= needs.size():
			continue
		var need := needs[i]
		var goods: bool = Balance.GOODS.has(need.id)
		var done: bool = need.have >= need.needed
		row.text.text = "%s Tk %d" % [(Balance.GOODS if goods else Balance.UPGRADES)[need.id].name, need.needed]
		row.count.text = "Selesai" if done else "%d/%d" % [need.have, need.needed]
		Parts.set_variation(row.count, "Good" if done else "Strong")
		row.meter.share = float(need.have) / need.needed
	var met := needs.all(func(need: Dictionary) -> bool: return need.have >= need.needed)
	button.show_offer("Naik kelas" if ready else "Uang kurang" if met else "Penuhi syarat dulu", Format.rupiah(shop.class_cost()), ready)
	return true


## Gambar kecil muka toko dengan warna kelasnya.
class ClassPreview extends Control:
	var _index := 0

	func _init() -> void:
		custom_minimum_size = Vector2(168, 138)
		size_flags_vertical = SIZE_SHRINK_BEGIN
		mouse_filter = MOUSE_FILTER_IGNORE

	func show_class(index: int) -> void:
		_index = index
		queue_redraw()

	func _draw() -> void:
		var style := ShopStyle.of(_index)
		var ci := ShopBrush.new()
		ShopArt.flat(ci, Rect2(4, 130, 160, 8), ShopArt.SHADOW, 4)
		ShopArt.block(ci, Rect2(6, 30, 156, 102), style.wall, 6)
		ShopArt.block(ci, Rect2(18, 66, 74, 46), Color("bfe6f2"), 4)
		for i in 3:
			ShopArt.flat(ci, Rect2(23 + i * 23, 86, 18, 23), ShopBackdrop.FLAGS[i], 3)
		ShopArt.block(ci, Rect2(104, 66, 44, 66), style.counter, 4)
		ShopArt.flat(ci, Rect2(111, 74, 30, 36), Color("bfe6f2"), 3)
		for i in 8:
			var color := style.awning_a if i % 2 == 0 else style.awning_b
			ShopArt.oval(ci, Vector2(12.0 + (i + 0.5) * 18.0, 56), Vector2(9, 9), color, 1.5)
			ci.draw_rect(Rect2(12 + i * 18, 36, 18, 20), color)
		ShopArt.block(ci, Rect2(24, 6, 120, 30), style.sign_fill, 8, 3)
		for i in _index + 1:
			ShopArt.shape(ci, ShopArt.star(Vector2(84 + (i - _index / 2.0) * 25, 20), 11, 5, 5), ShopTheme.YELLOW, 1.5)
		ci.paint(self)
