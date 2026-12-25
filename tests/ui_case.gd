extends "res://tests/test_case.gd"
## Pembantu untuk menguji layar lewat tombolnya. Setiap berkas test memakai `slot`
## sendiri, karena semuanya berjalan bersamaan dan tidak boleh menyentuh berkas pemain.

var slot := ""
## Jam tiruan untuk main.clock.
var now := 1000000


func save_file() -> String:
	return "user://%s.json" % slot


func hints_file() -> String:
	return "user://%s-petunjuk.cfg" % slot


func _open_app(path := "") -> Control:
	var main: Control = load("res://ui/main.tscn").instantiate()
	main.save_path = save_file() if path == "" else path
	main.hints_path = hints_file()
	main.clock = func() -> int: return now
	tree.root.add_child(main)
	main.set_process(false)
	await tree.process_frame
	await tree.process_frame
	return main


func _new_game() -> Control:
	_clean()
	return await _open_app()


## Membuka panel upgrade dan menunggu sampai berhenti bergerak.
func _open_sheet(main: Control) -> void:
	main.sheet.open()
	await _wait(0.45)


## Menjalankan `seconds` detik permainan.
func _run(main: Control, seconds: float) -> void:
	for i in ceili(seconds * 20.0):
		main._process(0.05)


func _press(main: Control, text: String) -> void:
	var button := _find(main, text)
	if button == null or button.disabled:
		check(false, "tombol '%s' tidak bisa ditekan" % text)
		return
	button.pressed.emit()


func _find(node: Node, text: String) -> Button:
	for button: Button in node.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and button.text.begins_with(text):
			return button
	return null


func _has_text(node: Node, text: String) -> bool:
	for label: Label in node.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and text in label.text:
			return true
	return false


func _check_layout(main: Control, screen: String) -> void:
	await tree.process_frame
	await tree.process_frame
	var width := main.get_viewport_rect().size.x
	for button: Button in main.find_children("*", "Button", true, false):
		if button.is_visible_in_tree():
			check(button.size.x >= 96 and button.size.y >= 96,
					"%s: tombol '%s' hanya %s" % [screen, button.text, button.size])
	for control: Control in main.find_children("*", "Control", true, false):
		if control.is_visible_in_tree():
			var rect := control.get_global_rect()
			check(rect.position.x >= -1 and rect.end.x <= width + 1,
					"%s: %s keluar layar %s" % [screen, control.name, rect])


func _touch(finger: int, at: Vector2, pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.pressed = pressed
	touch.position = at
	tree.root.push_input(touch, true)


## Lewat Input seperti di HP, sehingga mesin juga membuat mouse tiruan.
func _finger(finger: int, at: Vector2, pressed: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.index = finger
	touch.pressed = pressed
	touch.position = at
	Input.parse_input_event(touch)
	Input.flush_buffered_events()


## Ketukan dan geseran lewat Input, dengan koordinat viewport.
func _real(finger: int, at: Vector2, pressed: bool) -> void:
	_finger(finger, at * _screen_scale(), pressed)


func _real_tap(at: Vector2, finger := 0) -> void:
	_real(finger, at, true)
	_real(finger, at, false)


func _slide(finger: int, from: Vector2, to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = to * _screen_scale()
	event.relative = (to - from) * _screen_scale()
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _screen_scale() -> Vector2:
	return Vector2(tree.root.size) / tree.root.get_visible_rect().size


func _middle(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


## Toko kaya di kelas tertinggi dengan panel terbuka, supaya menahan tombol tidak kehabisan uang.
func _rich_game() -> Control:
	var main := await _new_game()
	main.shop.shop_class = 3
	give_money(main.shop, 9000000000000)
	main.refresh()
	await _open_sheet(main)
	return main


func _wait(seconds: float) -> void:
	await tree.create_timer(seconds).timeout


func _contrast(a: Color, b: Color) -> float:
	var light := maxf(_luminance(a), _luminance(b))
	var dark := minf(_luminance(a), _luminance(b))
	return (light + 0.05) / (dark + 0.05)


func _luminance(color: Color) -> float:
	var linear := color.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _saved() -> Dictionary:
	return SaveStore.load_state(save_file())


func _leftovers() -> Array[String]:
	var files: Array[String] = []
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with(slot):
			files.append(file)
	return files


func _clean() -> void:
	for file in _leftovers():
		DirAccess.remove_absolute("user://" + file)


func _close(main: Control) -> void:
	main.queue_free()
	await tree.process_frame


func _finish(main: Control) -> void:
	await _close(main)
	_clean()
