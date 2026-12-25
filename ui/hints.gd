class_name Hints
extends RefCounted
## Mengingat petunjuk yang sudah dilihat, terpisah dari simpanan permainan.

const DEFAULT_PATH := "user://petunjuk.cfg"
const SECTION := "dilihat"
const ORDER: Array[StringName] = [&"ketuk", &"beli", &"ramai"]
const WORDS := {
	&"ketuk": "Ketuk toko untuk memanggil pembeli",
	&"buka": "Uangmu cukup! Ketuk Upgrade.",
	&"beli": "Ketuk untuk membeli. Tahan untuk membeli terus.",
	&"ramai": "Mode Ramai siap! Ketuk untuk pendapatan 2x lipat.",
}

var _path: String
var _seen := {}


func _init(path := DEFAULT_PATH) -> void:
	_path = path
	var file := ConfigFile.new()
	if FileAccess.file_exists(path) and file.load(path) == OK:
		for id in ORDER:
			_seen[id] = file.get_value(SECTION, id, false) == true


func is_seen(id: StringName) -> bool:
	return _seen.get(id, false)


## Gagal menulis tidak mengganggu: petunjuk hanya muncul lagi di lain waktu.
func mark(id: StringName) -> void:
	if is_seen(id):
		return
	_seen[id] = true
	var file := ConfigFile.new()
	for other in ORDER:
		file.set_value(SECTION, other, is_seen(other))
	file.save(_path)


## Permainan baru: semua petunjuk muncul lagi.
func reset() -> void:
	_seen.clear()
	DirAccess.remove_absolute(_path)
