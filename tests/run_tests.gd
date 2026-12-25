extends SceneTree
## Menjalankan semua method `test_*` di berkas tests/test_*.gd.
## Tanpa argumen semua berkas dijalankan; `berkas.gd` atau `berkas.gd:test_nama`
## setelah `--` membatasinya.
## Error script saat test berjalan juga dihitung sebagai kegagalan.


class ErrorCounter extends Logger:
	var errors: Array[String] = []

	func _log_error(_function: String, file: String, line: int, code: String,
			rationale: String, _editor_notify: bool, error_type: int,
			_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			errors.append("%s:%d %s" % [file, line, rationale if rationale else code])


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var counter := ErrorCounter.new()
	OS.add_logger(counter)
	var passed := 0
	var failed := 0
	var only := OS.get_cmdline_user_args()
	for file in DirAccess.get_files_at("res://tests"):
		var wanted := Array(only).filter(func(arg: String) -> bool: return arg.get_slice(":", 0) == file)
		if not only.is_empty() and wanted.is_empty():
			continue
		if not file.begins_with("test_") or not file.ends_with(".gd") or file == "test_case.gd":
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			failed += 1
			print("FAIL %s: tidak bisa dimuat" % file)
			counter.errors.clear()
			continue
		for method in script.get_script_method_list():
			if not method.name.begins_with("test_"):
				continue
			if not wanted.is_empty() and not wanted.has(file) and not wanted.has(file + ":" + method.name):
				continue
			var test = script.new()
			test.tree = self
			counter.errors.clear()
			await test.call(method.name)
			var problems: Array = test.failures + counter.errors
			if problems.is_empty():
				passed += 1
			else:
				failed += 1
				for problem in problems:
					print("FAIL %s %s: %s" % [file, method.name, problem])
	if passed + failed == 0:
		failed = 1
		print("FAIL tidak ada test ditemukan")
	OS.remove_logger(counter)
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed else 0)
