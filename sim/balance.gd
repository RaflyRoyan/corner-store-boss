class_name Balance
extends RefCounted
## Semua angka aturan permainan. Ubah di sini untuk menyeimbangkan game.

const TICKS_PER_SECOND := 10
const MAX_TAPS_PER_SECOND := 12

## price = harga jual tingkat 1, step = kenaikan harga per tingkat.
## chance = rata-rata jumlah yang diambil satu pembeli tanpa keranjang tambahan.
## unlock = biaya membuka; 0 berarti dijual sejak awal.
## Biaya dari tingkat L ke L + 1 adalah cost * L * GOODS_GROWTH ^ (L - 1).
const GOODS: Dictionary = {
	&"beras": {"name": "Beras 1 kg", "price": 15000, "step": 2000, "chance": 0.25, "unlock": 0, "cost": 150000},
	&"mi": {"name": "Mi instan", "price": 3500, "step": 500, "chance": 0.9, "unlock": 0, "cost": 80000},
	&"telur": {"name": "Telur", "price": 2500, "step": 400, "chance": 0.6, "unlock": 0, "cost": 60000},
	&"air": {"name": "Air mineral", "price": 4000, "step": 500, "chance": 0.7, "unlock": 500000, "cost": 100000},
	&"roti": {"name": "Roti", "price": 6000, "step": 800, "chance": 0.5, "unlock": 2500000, "cost": 120000},
	&"sabun": {"name": "Sabun", "price": 8000, "step": 1000, "chance": 0.4, "unlock": 6000000, "cost": 140000},
	&"susu": {"name": "Susu", "price": 9000, "step": 1200, "chance": 0.4, "unlock": 15000000, "cost": 160000},
	&"minyak": {"name": "Minyak 1 L", "price": 20000, "step": 2500, "chance": 0.25, "unlock": 35000000, "cost": 200000},
}
const GOODS_GROWTH := 1.11
## Harga barang berlipat dua setiap kali mencapai tingkat ini.
const MILESTONES: Array[int] = [10, 25, 50, 75, 100, 125, 150, 175, 200]
## Tingkat barang tertinggi untuk setiap kelas toko.
const GOODS_MAX: Array[int] = [25, 60, 110, 200]

## Nilai pada tingkat L adalah base + step * L; satuannya ada di unit.
## Biaya tingkat berikutnya adalah cost * growth ^ L. max = tingkat tertinggi setiap kelas.
const UPGRADES: Dictionary = {
	&"kasir": {"name": "Kasir cepat", "unit": "pembeli per detik di setiap kasir",
			"base": 2.0, "step": 0.3, "cost": 80000, "growth": 2.0, "max": [8, 16, 24, 32]},
	&"meja": {"name": "Meja kasir tambahan", "unit": "kasir",
			"base": 1.0, "step": 1.0, "cost": 700000, "growth": 1000.0, "max": [1, 1, 2, 2]},
	&"promosi": {"name": "Promosi", "unit": "pembeli per ketukan",
			"base": 1.0, "step": 0.1, "cost": 200000, "growth": 2.1, "max": [5, 10, 18, 26]},
	&"karyawan": {"name": "Karyawan", "unit": "pembeli otomatis per detik",
			"base": 0.0, "step": 0.5, "cost": 150000, "growth": 1.95, "max": [6, 12, 20, 30]},
	&"perluasan": {"name": "Perluasan toko", "unit": "pembeli di dalam toko",
			"base": 8.0, "step": 2.0, "cost": 150000, "growth": 2.0, "max": [6, 11, 19, 26]},
	&"keranjang": {"name": "Keranjang belanja", "unit": "kali jumlah belanja",
			"base": 1.0, "step": 0.1, "cost": 500000, "growth": 2.0, "max": [5, 10, 20, 30]},
	&"pesta": {"name": "Pesta Mode Ramai", "unit": "detik Mode Ramai",
			"base": 10.0, "step": 1.5, "cost": 400000, "growth": 2.5, "max": [4, 8, 12, 20]},
	&"penjaga": {"name": "Penjaga malam", "unit": "bagian penghasilan saat aplikasi ditutup",
			"base": 0.2, "step": 0.05, "cost": 250000, "growth": 4.0, "max": [3, 6, 9, 12]},
}

## cost dan needs adalah syarat masuk ke kelas itu. rush = pembeli untuk memenuhi Mode Ramai.
const CLASSES: Array[Dictionary] = [
	{"name": "Warung", "cost": 0, "income": 1, "rush": 150, "needs": {}},
	{"name": "Toko Kelontong", "cost": 25000000, "income": 2, "rush": 500,
			"needs": {&"kasir": 6, &"karyawan": 5, &"mi": 22, &"air": 20}},
	{"name": "Minimarket", "cost": 30000000000, "income": 4, "rush": 1200,
			"needs": {&"kasir": 13, &"karyawan": 12, &"beras": 56, &"roti": 56}},
	{"name": "Supermarket", "cost": 500000000000, "income": 8, "rush": 2000,
			"needs": {&"meja": 2, &"perluasan": 16, &"susu": 92, &"minyak": 92}},
]

## Waktu pembeli memilih barang sebelum siap dilayani, dalam langkah.
const BROWSE_TICKS := 15
## Selama Mode Ramai kedatangan dikali persentase ini dan setiap penjualan dikali RUSH_SALE.
const RUSH_ARRIVALS := 150
const RUSH_SALE := 2

const OFFLINE_MAX_SECONDS := 4 * 3600
## Rentang rata-rata penghasilan yang ditampilkan.
const INCOME_TICKS := 50
## Kejadian terlama dibuang jika tidak ada yang mengambilnya.
const MAX_EVENTS := 1000
## Uang berhenti di sini, jauh di bawah batas bilangan 64-bit. Tabungan sebesar ini
## baru tercapai setelah berbulan-bulan bermain tanpa henti di tingkat tertinggi.
const MAX_MONEY := 4_000_000_000_000_000_000
