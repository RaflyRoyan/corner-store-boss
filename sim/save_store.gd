class_name SaveStore
extends RefCounted
## Satu slot simpanan berbentuk JSON, dengan satu cadangan berisi simpanan baik sebelumnya.

const VERSION := 1
const DEFAULT_PATH := "user://toko.json"
## Awalan teks untuk bilangan pecahan, diikuti 8 byte aslinya dalam heksadesimal.
const FLOAT_PREFIX := "f:"

## Sidik berkas utama yang terakhir terbukti baik, supaya menyimpan tidak perlu
## mengurai simpanan lama setiap kali.
static var _verified := {}


## `now` adalah waktu unix dari pemanggil. Ditulis ke berkas sementara dulu supaya
## simpanan lama utuh jika penulisan gagal, lalu simpanan lama menjadi cadangan.
static func save(shop: Shop, now: int, path := DEFAULT_PATH) -> bool:
	if now < 0:
		return false
	var data := shop.to_dict()
	data["version"] = VERSION
	data["saved_at"] = now
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	var text := JSON.stringify(_encode(data), "\t", false)
	file.store_string(text)
	file.close()
	return _replace(temp, text, path)


## Mengganti simpanan hanya jika berkas sementara terbaca utuh. FileAccess tidak
## melaporkan kegagalan menulis ke disk, jadi isinya harus dibaca ulang.
static func _replace(temp: String, text: String, path: String) -> bool:
	if FileAccess.get_file_as_bytes(temp) == text.to_utf8_buffer():
		var backed_up := _is_good(path) and DirAccess.rename_absolute(path, backup_path(path)) == OK
		if DirAccess.rename_absolute(temp, path) == OK:
			_verified[path] = text.hash()
			return true
		if backed_up:
			DirAccess.rename_absolute(backup_path(path), path)
	DirAccess.remove_absolute(temp)
	return false


## Hanya berkas yang bisa dimuat yang boleh menjadi cadangan.
static func _is_good(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	return FileAccess.get_file_as_string(path).hash() == _verified.get(path) or load_state(path).status == &"ok"


static func backup_path(path := DEFAULT_PATH) -> String:
	return path.get_basename() + ".cadangan.json"


## Seperti load_state(), tetapi memakai cadangan jika berkas utama hilang, kosong, atau rusak.
## Ditambah `from_backup`. Status rusak berarti ada berkas, tetapi tidak satu pun bisa dipakai.
static func load_latest(path := DEFAULT_PATH) -> Dictionary:
	var main := load_state(path)
	main.from_backup = false
	if main.status == &"ok":
		return main
	var backup := load_state(backup_path(path))
	backup.from_backup = backup.status == &"ok"
	return main if backup.status == &"kosong" else backup


## Menghapus simpanan dan cadangannya. Mengembalikan false jika ada yang masih tersisa.
static func erase(path := DEFAULT_PATH) -> bool:
	for file: String in [path, backup_path(path), path + ".tmp"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	return not FileAccess.file_exists(path) and not FileAccess.file_exists(backup_path(path))


## Mengembalikan {status, shop, saved_at}. Status: ok, kosong, atau rusak. Berkas tidak pernah diubah.
static func load_state(path := DEFAULT_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"status": &"kosong", "shop": null, "saved_at": 0}
	# parse() milik objek JSON tidak mencetak error mesin, berbeda dari JSON.parse_string().
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) == OK and json.data is Dictionary:
		var data: Dictionary = _decode(json.data)
		var saved_at: Variant = Shop.whole(data.get("saved_at"), 0, Shop.MAX_WHOLE)
		if saved_at != null and Shop.whole(data.get("version"), VERSION, VERSION) != null:
			var shop := Shop.from_dict(data)
			if shop != null:
				return {"status": &"ok", "shop": shop, "saved_at": saved_at}
	return {"status": &"rusak", "shop": null, "saved_at": 0}


## Mengganti nama berkas menjadi <nama>.rusak-<nomor>.json tanpa menimpa berkas lain.
static func set_aside(path := DEFAULT_PATH) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var number := 1
	var pattern := path.get_basename() + ".rusak-%d.json"
	while FileAccess.file_exists(pattern % number):
		number += 1
	return DirAccess.rename_absolute(path, pattern % number) == OK


## Pecahan desimal di JSON bisa bergeser pada digit terakhir saat dibaca Godot,
## jadi byte aslinya yang disimpan.
static func _encode(value: Variant) -> Variant:
	if value is float:
		var bytes := PackedByteArray()
		bytes.resize(8)
		bytes.encode_double(0, value)
		return FLOAT_PREFIX + bytes.hex_encode()
	return _map(value, _encode)


static func _decode(value: Variant) -> Variant:
	if value is String and value.begins_with(FLOAT_PREFIX):
		var hex: String = value.trim_prefix(FLOAT_PREFIX)
		# is_valid_hex_number() menerima tanda di depan, sedangkan hex_decode() tidak.
		if hex.length() == 16 and hex.is_valid_hex_number() and not hex[0] in "+-":
			return hex.hex_decode().decode_double(0)
	return _map(value, _decode)


static func _map(value: Variant, change: Callable) -> Variant:
	if value is Dictionary:
		var result := {}
		for key in value:
			result[key] = change.call(value[key])
		return result
	if value is Array:
		return value.map(change)
	return value
