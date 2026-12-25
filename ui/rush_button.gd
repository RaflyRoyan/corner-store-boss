class_name RushButton
extends BigButton
## Tombol Mode Ramai: mengisi, siap diketuk, lalu menghitung mundur.
## Ketukan sebelum penuh hanya menggoyangkan tombol.

enum State { FILLING, READY, ACTIVE }

const STYLES := {State.FILLING: "RushFilling", State.READY: "RushReady", State.ACTIVE: "RushActive"}
const SHAKE_SECONDS := 0.4
const WIDTH := 236.0
const SIDE := 14.0

var state := State.FILLING
var title := Parts.label("", "Strong")
var detail := Parts.label("", "Muted")
var meter := Meter.new(13.0)

var _shown := -1
var _whole := 1.0
var _shake_left := 0.0
var _beat := 0.0
var _content := Parts.column(4)


func _init() -> void:
	super()
	theme_type_variation = STYLES[state]
	custom_minimum_size = Vector2(WIDTH, 124)
	for label: Label in [title, detail]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_content.add_child(label)
	_content.add_child(meter)
	_content.alignment = BoxContainer.ALIGNMENT_CENTER
	_fill(_content, SIDE)
	set_process(false)


## Tulisan hanya diganti saat angkanya berubah.
func refresh(shop: Shop) -> void:
	if shop.rush_left > 0.0:
		_change(State.ACTIVE)
		_whole = maxf(_whole, shop.rush_left)
		_say(ceili(shop.rush_left), "RAMAI! 2x", "%d detik lagi")
		meter.share = shop.rush_left / _whole
		return
	_whole = 1.0
	if shop.rush_meter >= 1.0:
		_change(State.READY)
		_say(0, "Mode Ramai!", "Ketuk! Hasil 2x")
		meter.share = 1.0
	else:
		_change(State.FILLING)
		_say(int(shop.rush_meter * 100.0), "Mode Ramai", "%d%% terisi")
		meter.share = shop.rush_meter


## Balasan untuk ketukan yang belum berpengaruh.
func refuse() -> void:
	_shake_left = SHAKE_SECONDS
	set_process(true)


func _say(number: int, title_text: String, detail_text: String) -> void:
	if _shown == number:
		return
	_shown = number
	title.text = title_text % number if "%d" in title_text else title_text
	detail.text = detail_text % number if "%d" in detail_text else detail_text


func _process(delta: float) -> void:
	_shake_left = maxf(0.0, _shake_left - delta)
	_content.position.x = SIDE + sin(_shake_left * 40.0) * 12.0 * _shake_left / SHAKE_SECONDS
	if state == State.READY:
		_beat += delta
		pivot_offset = size / 2.0
		scale = Vector2.ONE * (1.0 - 0.02 + 0.02 * sin(_beat * 7.0))
	elif _shake_left == 0.0:
		scale = Vector2.ONE
		set_process(false)


func _change(next: State) -> void:
	if state == next:
		return
	state = next
	_shown = -1
	_beat = 0.0
	Parts.set_variation(self, STYLES[state])
	Parts.set_variation(title, "OnGreenStrong" if state == State.ACTIVE else "Strong")
	Parts.set_variation(detail, "OnGreen" if state == State.ACTIVE else "Strong" if state == State.READY else "Muted")
	meter.fill = ShopTheme.GREEN if state == State.FILLING else ShopTheme.RED if state == State.READY else ShopTheme.YELLOW
	set_process(true)
