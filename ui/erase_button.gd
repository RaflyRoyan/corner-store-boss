class_name EraseButton
extends HoldButton
## Tombol untuk hal yang tidak bisa dibatalkan: harus ditahan sampai batangnya penuh.

signal confirmed

const SECONDS := 1.5

var _held := 0.0
var _meter := Meter.new(16.0)


func _init() -> void:
	super()
	text = "Tahan untuk menghapus"
	theme_type_variation = "Danger"
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	custom_minimum_size.y = 116
	_meter.fill = ShopTheme.YELLOW
	_meter.set_anchors_preset(PRESET_BOTTOM_WIDE)
	_meter.offset_left = 20
	_meter.offset_right = -20
	_meter.offset_top = -26
	_meter.offset_bottom = -10
	add_child(_meter)
	set_process(false)


func _on_down() -> void:
	super()
	_held = 0.0
	set_process(true)


func _process(delta: float) -> void:
	if not _holding:
		_held = 0.0
		set_process(false)
	else:
		_held += delta
	_meter.share = _held / SECONDS
	if _held >= SECONDS:
		stop_hold()
		confirmed.emit()
