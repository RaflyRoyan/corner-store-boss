extends SceneTree
## Dijalankan test_dialog.gd di proses sendiri: menekan tombol kembali lalu "Keluar".
## Aplikasi harus berhenti dengan kode 0; jika tidak, skrip ini berhenti dengan kode 3.

const Case := preload("res://tests/ui_case.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var case := Case.new()
	case.tree = self
	case.slot = "quit_app_toko"
	var main: Control = await case._new_game()
	main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await case._wait(0.5)
	case._real_tap(case._middle(case._find(main.dialog, "Keluar")))
	case._clean()
	await case._wait(3.0)
	quit(3)
