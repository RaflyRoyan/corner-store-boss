class_name UpgradeSheet
extends Control
## Panel upgrade yang naik dari bawah saat diminta. Toko tetap berjalan dan rak tetap
## terlihat di atasnya. Mengetuk di luar panel menutupnya.

signal opened
signal closed

const RISE := 0.24
## Lebih cepat dari saat terbuka supaya pemain segera kembali bermain.
const FALL := 0.16
## Jari lain mungkin masih mengetuk toko saat panel dibuka.
const GUARD_MSEC := 300
const SHARE := 0.76

var is_open := false
var panel: PanelContainer
var close_button := BigButton.new()

var _list: UpgradeList
var _shade := ColorRect.new()
## 0 tertutup, 1 terbuka penuh.
var _slide := 0.0
var _opened_msec := 0
var _bottom := MarginContainer.new()


func _init(list: UpgradeList) -> void:
	_list = list
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_shade.color = Color(ShopTheme.INK, 0.45)
	_shade.set_anchors_preset(PRESET_FULL_RECT)
	_shade.gui_input.connect(_on_shade_input)
	add_child(_shade)
	close_button.theme_type_variation = "Close"
	close_button.draw.connect(_draw_cross)
	close_button.pressed.connect(close)
	var title := Parts.label("Upgrade", "Title")
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.size_flags_vertical = SIZE_SHRINK_CENTER
	var top := MarginContainer.new()
	top.add_theme_constant_override("margin_left", 24)
	top.add_theme_constant_override("margin_right", 8)
	top.add_theme_constant_override("margin_top", 8)
	top.add_child(Parts.row(8, [title, close_button]))
	_bottom.size_flags_vertical = SIZE_EXPAND_FILL
	_bottom.add_child(list)
	panel = Parts.panel("Sheet", Parts.column(0, [top, _bottom]))
	panel.mouse_filter = MOUSE_FILTER_STOP
	add_child(panel)
	resized.connect(_place)
	hide()


## Jarak dari bilah navigasi HP.
func set_bottom_margin(value: int) -> void:
	_bottom.add_theme_constant_override("margin_bottom", value)


func open() -> void:
	if is_open:
		return
	is_open = true
	_opened_msec = Time.get_ticks_msec()
	_list.locked = true
	show()
	if DisplayServer.accessibility_should_reduce_animation() == 1:
		_slide = 1.0
	_place()
	opened.emit()


func close() -> void:
	if not is_open:
		return
	is_open = false
	_list.locked = true
	get_tree().call_group(HoldButton.GROUP, &"stop_hold")
	closed.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	_slide = move_toward(_slide, 1.0 if is_open else 0.0, delta / (RISE if is_open else FALL))
	_list.locked = _slide < 1.0
	_place()
	if _slide == 0.0:
		hide()


func _place() -> void:
	var tall := floorf(size.y * SHARE)
	var eased := 1.0 - pow(1.0 - _slide, 3.0)
	panel.size = Vector2(size.x, tall)
	panel.position = Vector2(0, size.y - tall * eased)
	_shade.modulate.a = _slide


func _on_shade_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed
	if pressed and Time.get_ticks_msec() - _opened_msec >= GUARD_MSEC:
		close()


func _draw_cross() -> void:
	var center := close_button.size / 2.0
	for side in [-1.0, 1.0]:
		close_button.draw_line(center + Vector2(-13 * side, -13), center + Vector2(13 * side, 13), ShopTheme.INK, 7.0, true)
