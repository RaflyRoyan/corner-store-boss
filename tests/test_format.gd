extends "res://tests/test_case.gd"


func test_rupiah() -> void:
	var cases := {
		0: "Rp 0", 950: "Rp 950", 12500: "Rp 12.500", 999999: "Rp 999.999",
		1000000: "Rp 1 jt", 1250000: "Rp 1,25 jt", 1259999: "Rp 1,25 jt", 12500000: "Rp 12,5 jt",
		125900000: "Rp 125 jt", 999999999: "Rp 999 jt", 3400000000: "Rp 3,4 M", 3050000000: "Rp 3,05 M",
		5600000000000: "Rp 5,6 T", 7800000000000000: "Rp 7.800 T", 1200000000000000000: "Rp 1.200.000 T",
		9223372036854775807: "Rp 9.223.372 T", -1500: "-Rp 1.500",
	}
	for amount: int in cases:
		check(Format.rupiah(amount) == cases[amount], "%d menjadi %s" % [amount, Format.rupiah(amount)])


## Angka yang terus berubah selalu memakai tiga angka penting, jadi lebarnya tetap.
func test_steady_width() -> void:
	check(Format.steady(3400000000) == "Rp 3,40 M", Format.steady(3400000000))
	check(Format.steady(12000000) == "Rp 12,0 jt", Format.steady(12000000))
	check(Format.steady(12500) == "Rp 12.500", Format.steady(12500))
	var widths := {}
	for amount in range(1000000, 9990000, 12345):
		widths[roundi(ShopArt.text_width(Format.steady(amount), 40))] = true
	check(widths.size() == 1, "lebar berubah-ubah: %s" % [widths.keys()])


func test_per_second() -> void:
	check(Format.per_second(0.0) == "Rp 0 /detik", Format.per_second(0.0))
	check(Format.per_second(3200.4) == "Rp 3.200 /detik", Format.per_second(3200.4))


func test_decimal() -> void:
	check(Format.decimal(1.3) == "1,3", Format.decimal(1.3))
	check(Format.decimal(1.0) == "1,0", Format.decimal(1.0))
	check(Format.decimal(0.25, 2) == "0,25", Format.decimal(0.25, 2))


func test_duration() -> void:
	check(Format.duration(59) == "59 detik", Format.duration(59))
	check(Format.duration(150) == "2 menit", Format.duration(150))
	check(Format.duration(3600) == "1 jam", Format.duration(3600))
	check(Format.duration(86399) == "23 jam 59 menit", Format.duration(86399))
	check(Format.duration(86400) == "1 hari", Format.duration(86400))
	check(Format.duration(400 * 86400 + 5 * 3600 + 120) == "400 hari 5 jam", Format.duration(400 * 86400 + 5 * 3600 + 120))
	check(Format.duration(7500) == "2 jam 5 menit", Format.duration(7500))
