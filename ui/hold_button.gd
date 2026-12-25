class_name HoldButton
extends BigButton
## Dasar tombol yang ditahan. Tahanan berhenti jika jari bergeser keluar, daftar digulir,
## dialog terbuka, aplikasi ditinggalkan, atau tombol tersembunyi, dan tidak berlanjut
## sampai ditekan lagi.

const GROUP := &"tombol_tahan"
const MOUSE := -1

var _holding := false
## Tekanan ini sudah dipakai atau dibatalkan, jadi melepasnya tidak berarti apa-apa.
var _spent := false
## Jari yang menahan, atau MOUSE untuk mouse sungguhan.
var _finger := MOUSE


func _init() -> void:
	super()
	add_to_group(GROUP)
	button_down.connect(_on_down)
	button_up.connect(_on_up)


func is_holding() -> bool:
	return _holding


## Membatalkan tekanan yang sedang berlangsung.
func stop_hold() -> void:
	_holding = false
	_spent = true


func _on_down() -> void:
	_holding = true
	_spent = false


func _on_up() -> void:
	_holding = false


## Mouse tiruan dari jari pertama diabaikan karena sentuhannya sendiri juga sampai di sini.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if event is InputEventMouseButton and event.pressed and not _holding and _is_inside(event.position):
			_finger = MOUSE
		elif event is InputEventMouseMotion and _finger == MOUSE:
			_check_place(event.position)
	elif event is InputEventScreenTouch:
		# Tombol bisa sudah ditekan lewat mouse tiruan, yang selalu milik jari pertama.
		if event.pressed and (not _holding or event.index == 0) and _is_inside(event.position):
			_finger = event.index
	elif event is InputEventScreenDrag and event.index == _finger:
		_check_place(event.position)


func _check_place(at: Vector2) -> void:
	if (_holding or not _spent) and not _is_inside(at):
		stop_hold()



func _is_inside(at: Vector2) -> bool:
	return is_visible_in_tree() and Rect2(Vector2.ZERO, size).has_point(get_global_transform_with_canvas().affine_inverse() * at)


func _notification(what: int) -> void:
	if what == NOTIFICATION_SCROLL_BEGIN or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT \
			or (what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree()):
		stop_hold()
