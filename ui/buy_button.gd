class_name BuyButton
extends HoldButton
## Tombol beli dengan harga. Menahannya membeli berulang sampai uang tidak cukup
## atau tahanan berhenti.

const HOLD_DELAY := 0.4
const REPEAT_SLOW := 0.14
const REPEAT_FAST := 0.05
const SHAKE_SECONDS := 0.35
const STYLES := {true: "Buy", false: "BuyOff"}

## Mencoba membeli sekali; false jika tidak bisa.
var action: Callable
var repeats := true
var affordable := false
var note := ""
var price := ""

var _wait := 0.0
var _pace := REPEAT_SLOW
var _shake_left := 0.0
var _press := 0.0
var _note_label := Parts.label("", "BuyNoteOff")
var _price_label := Parts.label("", "BuyPriceOff")
var _content := Parts.column(0, [_note_label, _price_label])


func _init(try_buy: Callable) -> void:
	super()
	action = try_buy
	theme_type_variation = STYLES[false]
	custom_minimum_size.x = 190
	_content.alignment = BoxContainer.ALIGNMENT_CENTER
	for label: Label in [_note_label, _price_label]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_price_label.hide()
	_fill(_content, 6)
	pressed.connect(_on_pressed)
	set_process(false)


## `price_text` kosong berarti tidak ada lagi yang bisa dibeli.
func show_offer(verb: String, price_text: String, can_buy: bool) -> void:
	if note != verb:
		note = verb
		_note_label.text = verb
	if price != price_text:
		price = price_text
		_price_label.text = price_text
		_price_label.visible = price_text != ""
	if affordable != can_buy:
		affordable = can_buy
		Parts.set_variation(self, STYLES[can_buy])
		Parts.set_variation(_note_label, "BuyNote" if can_buy else "BuyNoteOff")
		Parts.set_variation(_price_label, "BuyPrice" if can_buy else "BuyPriceOff")


func _on_down() -> void:
	super()
	_holding = repeats
	_wait = HOLD_DELAY
	_pace = REPEAT_SLOW
	_press = 1.0
	set_process(true)


func _on_pressed() -> void:
	if not _spent and not action.call():
		_shake_left = SHAKE_SECONDS
		set_process(true)


func _process(delta: float) -> void:
	if _holding:
		_wait -= delta
		while _holding and _wait <= 0.0:
			_wait += _pace
			_pace = maxf(REPEAT_FAST, _pace * 0.9)
			_spent = true
			_holding = action.call()
			_press = 1.0
	else:
		_press = move_toward(_press, 0.0, delta * 8.0)
	_shake_left = maxf(0.0, _shake_left - delta)
	pivot_offset = size / 2.0
	scale = Vector2.ONE * (1.0 - 0.05 * _press)
	_content.position.x = 6.0 + sin(_shake_left * 45.0) * 10.0 * _shake_left / SHAKE_SECONDS
	if not _holding and _press == 0.0 and _shake_left == 0.0:
		set_process(false)
