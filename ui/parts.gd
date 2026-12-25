class_name Parts
extends RefCounted
## Pembuat komponen kecil yang dipakai semua layar.


static func label(text := "", variation := "", wrap := false) -> Label:
	var node := Label.new()
	node.text = text
	node.theme_type_variation = variation
	if wrap:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node


## Semua tombol meneruskan sentuhan (PASS) supaya geseran di atasnya tetap menggulir.
static func button(text: String, variation := "", action := Callable()) -> Button:
	var node := Button.new()
	node.text = text
	node.theme_type_variation = variation
	node.custom_minimum_size = Vector2(ShopTheme.TOUCH, ShopTheme.TOUCH)
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	node.focus_mode = Control.FOCUS_NONE
	if action.is_valid():
		node.pressed.connect(action)
	return node


static func panel(variation: String, content: Control = null) -> PanelContainer:
	var node := PanelContainer.new()
	node.theme_type_variation = variation
	node.mouse_filter = Control.MOUSE_FILTER_PASS
	if content != null:
		node.add_child(content)
	return node


static func column(separation := 8, children: Array = []) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return _fill(node, separation, children)


static func row(separation := 8, children: Array = []) -> HBoxContainer:
	return _fill(HBoxContainer.new(), separation, children)


## Area gulir vertikal; `content` memenuhi lebarnya dengan jarak tepi.
static func scroll(content: Control) -> ScrollContainer:
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8 if side in ["left", "right"] else 4)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(content)
	var node := ScrollContainer.new()
	node.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	node.scroll_deadzone = 20
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	node.add_child(margin)
	return node


## Mengganti gaya menghitung ulang tema, jadi hanya dilakukan jika berubah.
static func set_variation(node: Control, variation: String) -> void:
	if node.theme_type_variation != variation:
		node.theme_type_variation = variation


static func _fill(node: BoxContainer, separation: int, children: Array) -> BoxContainer:
	node.add_theme_constant_override("separation", separation)
	for child: Control in children:
		node.add_child(child)
	return node
