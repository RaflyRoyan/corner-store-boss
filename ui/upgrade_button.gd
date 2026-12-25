class_name UpgradeButton
extends BigButton
## Tombol besar di bawah toko yang membuka panel upgrade. Tulisan kecilnya menjawab
## satu pertanyaan: sudah ada yang bisa dibeli, atau berapa uang yang masih kurang.

var _shop: Shop
var _goal := {}
var _count := -1
var _money := -1
var _bright := false
var _beat := 0.0
var _icon := ShopArt.Part.new(_paint_icon)
var _title := Parts.label("Upgrade", "BigOn")
var _detail := Parts.label("", "BigNoteOn")
var _meter := Meter.new(14.0)


func _init() -> void:
	super()
	custom_minimum_size.y = 124
	theme_type_variation = "Upgrade"
	size_flags_horizontal = SIZE_EXPAND_FILL
	_meter.fill = ShopTheme.YELLOW
	_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var words := Parts.column(0, [_title, _detail, _meter])
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var room := Control.new()
	room.custom_minimum_size.x = 76
	_fill(Parts.row(14, [room, words]), 18)
	add_child(_icon)
	resized.connect(func() -> void: _icon.position = Vector2(56, size.y / 2.0 - 3.0))


func setup(shop: Shop) -> void:
	_shop = shop
	_money = -1


func show_goal(goal: Dictionary) -> void:
	_goal = goal
	_money = -1
	refresh(_count)


## `count` banyaknya barang dan peningkatan yang uangnya cukup.
func refresh(count: int) -> void:
	if _shop == null or (_count == count and _money == _shop.money):
		return
	_count = count
	_money = _shop.money
	var to_class: bool = _goal.get("kind", &"") == &"kelas" and _shop.class_cost() >= 0
	var cost := _shop.class_cost() if to_class else _cheapest()
	var words := "Semua sudah maksimal"
	if to_class:
		words = "Siap naik kelas!" if _shop.can_upgrade_class() else "Naik kelas: kurang " + Format.rupiah(maxi(0, cost - _money))
	elif count > 0:
		words = "%d bisa dibeli" % count
	elif cost >= 0:
		words = "Kurang " + Format.rupiah(cost - _money)
	if _detail.text != words:
		_detail.text = words
	var ready := _shop.can_upgrade_class() if to_class else count > 0
	_meter.visible = not ready and cost > 0
	_meter.share = float(_money) / maxi(1, cost)
	if _bright != ready:
		_bright = ready
		Parts.set_variation(self, "UpgradeReady" if ready else "Upgrade")
		Parts.set_variation(_title, "BigInk" if ready else "BigOn")
		Parts.set_variation(_detail, "BigNoteInk" if ready else "BigNoteOn")
		_icon.queue_redraw()


func detail_text() -> String:
	return _detail.text


func _cheapest() -> int:
	var best := -1
	for id: StringName in _shop.levels:
		var cost := _shop.cost(id)
		if cost >= 0 and (best < 0 or cost < best):
			best = cost
	return best


## Panah melompat pelan hanya saat ada yang bisa dibeli.
func _process(delta: float) -> void:
	_beat = _beat + delta if _bright else 0.0
	_icon.scale = Vector2.ONE * (1.0 + 0.05 * sin(_beat * 5.0))


func _paint_icon(ci: ShopBrush) -> void:
	ShopArt.oval(ci, Vector2.ZERO, Vector2(38, 38), ShopTheme.GREEN if _bright else ShopTheme.CREAM, 4.0, ShopTheme.GREEN_DARK)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(0, -23), Vector2(21, 1), Vector2(9, 1), Vector2(9, 21),
			Vector2(-9, 21), Vector2(-9, 1), Vector2(-21, 1)]), ShopTheme.CREAM if _bright else ShopTheme.GREEN)
