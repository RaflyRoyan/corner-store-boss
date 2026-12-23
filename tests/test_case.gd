extends RefCounted
## Kelas dasar semua test. Penguji mengisi `tree` sebelum menjalankan test.

var tree: SceneTree
var failures: Array[String] = []


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
