class_name ShopDialog
extends Control
## Dialog di atas semua layar. Menutup sentuhan ke layar di belakangnya.

signal opened

## Dialog bisa muncul tepat di bawah jari, jadi ketukan ganda tidak boleh ikut menyetujuinya.
const PAUSE_MSEC := 350

## Gambar kecil di atas judul, hanya untuk kabar baik.
var _icon := ShopIcon.new(&"karyawan", 120.0)
var _title := Parts.label("", "Title", true)
var _amount := Parts.label("", "Amount", true)
var _text := Parts.label("", "", true)
var _confirm := Parts.button("", "Primary", _on_confirm)
var _cancel := Parts.button("", "", cancel)
var _erase := EraseButton.new()
var _buttons := Parts.column(16)
var _box: PanelContainer
var _age := 1.0
var _action: Callable
var _shown_msec := 0


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(ShopTheme.INK, 0.65)
	shade.set_anchors_preset(PRESET_FULL_RECT)
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	add_child(center)
	_icon.size_flags_horizontal = SIZE_SHRINK_CENTER
	_amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for button: Control in [_confirm, _cancel, _erase]:
		_buttons.add_child(button)
	_erase.confirmed.connect(confirm)
	_box = Parts.panel("Dialog", Parts.column(20, [_icon, _title, _amount, _text, _buttons]))
	_box.custom_minimum_size.x = 620
	center.add_child(_box)
	hide()


## Tanpa `cancel_text`, hanya ada satu tombol dan menutup dialog berarti menyetujuinya.
## Untuk hal berbahaya, tombol aman ada di atas dan menonjol. Dengan `erase`, menyetujui
## juga harus ditahan. `amount` adalah angka besar untuk kabar baik.
func ask(title: String, text: String, confirm_text: String, action: Callable,
		danger := false, cancel_text := "Batal", erase := false, amount := "") -> void:
	_title.text = title
	_icon.visible = cancel_text == ""
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if _icon.visible else HORIZONTAL_ALIGNMENT_LEFT
	_text.horizontal_alignment = _title.horizontal_alignment
	_amount.text = amount
	_amount.visible = amount != ""
	_text.text = text.replace("Rp ", "Rp\u00a0")
	_confirm.text = confirm_text
	Parts.set_variation(_confirm, "DangerQuiet" if danger else "Primary")
	Parts.set_variation(_cancel, "Primary" if danger else "")
	_buttons.move_child(_cancel, 0 if danger else 1)
	_cancel.text = cancel_text
	_cancel.visible = cancel_text != ""
	_confirm.visible = not erase
	_erase.visible = erase
	_action = action
	_shown_msec = Time.get_ticks_msec()
	_age = 0.0
	show()
	get_tree().call_group(HoldButton.GROUP, &"stop_hold")
	opened.emit()


## Muncul sedikit membesar, tanpa menunda tombolnya.
func _process(delta: float) -> void:
	if _age >= 1.0:
		return
	_age = minf(1.0, _age + delta / 0.18)
	if DisplayServer.accessibility_should_reduce_animation() == 1:
		_age = 1.0
	_box.pivot_offset = _box.size / 2.0
	_box.scale = Vector2.ONE * lerpf(0.9, 1.0, 1.0 - pow(1.0 - _age, 3.0))


func _on_confirm() -> void:
	if Time.get_ticks_msec() - _shown_msec >= PAUSE_MSEC:
		confirm()


func confirm() -> void:
	hide()
	_action.call()


func cancel() -> void:
	if _cancel.visible:
		hide()
	else:
		confirm()
