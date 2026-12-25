class_name BigButton
extends Button
## Dasar tombol dengan isi sendiri. Tombol Godot sudah melayani setiap jari secara terpisah,
## sehingga bisa ditekan sambil jari lain mengetuk toko.


## PASS supaya geseran di atas tombol tetap menggulir daftar.
func _init() -> void:
	focus_mode = FOCUS_NONE
	mouse_filter = MOUSE_FILTER_PASS
	custom_minimum_size = Vector2(ShopTheme.TOUCH, ShopTheme.TOUCH)


## Isi tombol tanpa menahan sentuhan.
func _fill(content: Control, side := 14.0) -> void:
	content.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	content.offset_left = side
	content.offset_right = -side
	add_child(content)
	for node: Control in [content] + content.find_children("*", "Control", true, false):
		node.mouse_filter = MOUSE_FILTER_IGNORE
