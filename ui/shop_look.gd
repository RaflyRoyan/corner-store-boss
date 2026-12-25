class_name ShopLook
extends RefCounted
## Penampilan satu orang.

@warning_ignore_start("integer_division")

const SKINS: Array[Color] = [Color("f6cfa8"), Color("e6b07e"), Color("d09560"), Color("b67a4a"), Color("98633c")]
const HAIRS: Array[Color] = [Color("2b201c"), Color("3d2a20"), Color("5a3622"), Color("251d2b")]
const TOPS: Array[Color] = [Color("e2574c"), Color("2f8fc0"), Color("f2b035"), Color("4fa36a"),
	Color("8c62b8"), Color("ee8a55"), Color("3f63a8"), Color("e77fa4")]
const BOTTOMS: Array[Color] = [Color("3b5273"), Color("5b4636"), Color("6f7d86"), Color("2f3f4a"), Color("8c6f4a")]
const VEILS: Array[Color] = [Color("e7a6b8"), Color("6fb3a8"), Color("b59bd6"), Color("f0d9a8"), Color("5f86b8")]
## Banyaknya penampilan berbeda.
const CAST := 24
## Urutan jenis orang; dipilih bergilir supaya antrean selalu beragam.
const KINDS: Array[StringName] = [&"pria", &"hijab", &"anak", &"ibu", &"kakek", &"remaja", &"hijab", &"bapak", &"nenek", &"pemuda"]

static var _cast := {}

var kind := &"pria"
var skin := SKINS[1]
var hair := HAIRS[0]
var style := &"pendek"
var top := TOPS[0]
var bottom := BOTTOMS[0]
var accent := Color("fff6de")
var pattern := &"polos"
var width := 1.0
var height := 1.0
var dress := false
var glasses := false
var mustache := false
## Gambar jadi untuk penampilan ini; diisi oleh ShopPerson.
var art := {}


## Penampilan dipilih dari barisan tetap supaya gambarnya bisa dipakai ulang.
static func customer(index: int) -> ShopLook:
	if not _cast.has(index):
		_cast[index] = _make(index)
	return _cast[index]


static func _make(id: int) -> ShopLook:
	var look := ShopLook.new()
	var n := id * 7
	look.kind = KINDS[(id * 3) % KINDS.size()]
	look.skin = SKINS[(n + id / 5) % SKINS.size()]
	look.hair = HAIRS[(n / 3) % HAIRS.size()]
	look.top = TOPS[(id * 3) % TOPS.size()]
	look.bottom = BOTTOMS[(n / 2) % BOTTOMS.size()]
	look.width = [0.94, 1.12, 1.0, 1.26][(n / 4) % 4]
	look.pattern = [&"polos", &"garis", &"kancing", &"batik"][id % 4]
	match look.kind:
		&"pria":
			look.style = [&"keriting", &"pendek"][id / 10 % 2]
		&"pemuda":
			look.style = &"topi"
			look.accent = TOPS[(n + 3) % TOPS.size()]
		&"bapak":
			look.style = &"peci"
			look.pattern = &"batik"
			look.mustache = true
			look.width = 1.28
		&"kakek":
			look.style = &"botak"
			look.hair = Color("e9e4da")
			look.mustache = true
			look.glasses = true
			look.height = 0.94
		&"nenek":
			look.style = &"konde"
			look.hair = Color("d8d3cc")
			look.glasses = true
			look.dress = true
			look.pattern = &"batik"
			look.height = 0.9
		&"ibu":
			look.style = [&"konde", &"panjang"][id / 10 % 2]
			look.dress = true
		&"remaja":
			look.style = [&"panjang", &"kuncir"][id / 10 % 2]
			look.width = 0.92
		&"hijab":
			look.style = &"hijab"
			look.accent = VEILS[(n / 2) % VEILS.size()]
			look.dress = id % 3 != 0
		&"anak":
			# Seragam SD.
			look.style = [&"pendek", &"kuncir"][(id / 2) % 2]
			look.pattern = &"seragam"
			look.top = Color("fffdf6")
			look.bottom = Color("c0392b")
			look.width = 0.98
			look.height = 0.78
	return look


## Seragam pekerja mengikuti warna kelas toko.
static func owner(apron: Color) -> ShopLook:
	var look := ShopLook.new()
	look.style = &"ikat"
	look.accent = ShopTheme.YELLOW
	look.top = Color("fff1cf")
	look.pattern = &"celemek"
	look.bottom = apron
	look.width = 1.1
	return look


static func employee(index: int, apron: Color) -> ShopLook:
	var look := ShopLook.new()
	look.skin = SKINS[(index * 2 + 2) % SKINS.size()]
	look.style = [&"topi", &"hijab", &"kuncir", &"topi"][index % 4]
	look.accent = apron.lightened(0.25) if look.style == &"hijab" else apron
	look.top = Color("f6d27a")
	look.pattern = &"celemek"
	look.bottom = apron
	return look
