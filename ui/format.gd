class_name Format
extends RefCounted
## Mengubah angka menjadi teks untuk pemain. Uang selalu dibulatkan ke bawah.

const UNITS := [
	[1000000000000, "T"], [1000000000, "M"], [1000000, "jt"],
]


static func number(n: int) -> String:
	var digits := str(absi(n))
	var at := digits.length() - 3
	while at > 0:
		digits = digits.insert(at, ".")
		at -= 3
	return ("-" if n < 0 else "") + digits


## Contoh: Rp 12.500, Rp 1,25 jt, Rp 3,4 M, Rp 7.800 T.
static func rupiah(n: int) -> String:
	return _money(n, false)


## Seperti rupiah(), tetapi selalu tiga angka penting supaya lebarnya tidak berubah.
static func steady(n: int) -> String:
	return _money(n, true)


static func per_second(value: float) -> String:
	return rupiah(int(value)) + " /detik"


static func _money(n: int, keep_zeros: bool) -> String:
	var sign_text := "-Rp " if n < 0 else "Rp "
	n = absi(n)
	for unit: Array in UNITS:
		var size: int = unit[0]
		if n < size:
			continue
		@warning_ignore("integer_division")
		var whole := n / size
		var places := 2 if whole < 10 else 1 if whole < 100 else 0
		if places == 0:
			return "%s%s %s" % [sign_text, number(whole), unit[1]]
		@warning_ignore("integer_division")
		var part := (n % size) / (size / (100 if places == 2 else 10))
		var decimals := str(part).pad_zeros(places)
		if not keep_zeros:
			decimals = decimals.rstrip("0")
		return "%s%d%s %s" % [sign_text, whole, "" if decimals == "" else "," + decimals, unit[1]]
	return sign_text + number(n)


static func decimal(value: float, digits := 1) -> String:
	return String.num(value, digits).pad_decimals(digits).replace(".", ",")


@warning_ignore_start("integer_division")
## Contoh: 40 detik, 12 menit, 2 jam 5 menit, 3 hari 4 jam.
static func duration(seconds: int) -> String:
	if seconds < 60:
		return "%d detik" % seconds
	var minutes := seconds / 60
	if minutes < 60:
		return "%d menit" % minutes
	if minutes < 1440:
		return _pair(minutes / 60, "jam", minutes % 60, "menit")
	return _pair(minutes / 1440, "hari", minutes / 60 % 24, "jam")


static func _pair(big: int, big_unit: String, small: int, small_unit: String) -> String:
	var text := "%d %s" % [big, big_unit]
	return text if small == 0 else text + " %d %s" % [small, small_unit]
