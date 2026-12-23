class_name Balance
extends RefCounted
## Semua angka aturan permainan. Ubah di sini untuk menyeimbangkan game.

## life = jumlah hari barang bisa dijual; 0 berarti tidak kedaluwarsa.
const ITEMS := {
	&"beras": {"name": "Beras 1 kg", "cost": 13000, "market": 15000, "life": 0, "weight": 3},
	&"mi": {"name": "Mi instan", "cost": 2800, "market": 3500, "life": 0, "weight": 5},
	&"telur": {"name": "Telur", "cost": 2000, "market": 2500, "life": 10, "weight": 4},
	&"susu": {"name": "Susu", "cost": 5500, "market": 7000, "life": 7, "weight": 3},
	&"roti": {"name": "Roti", "cost": 4000, "market": 5500, "life": 3, "weight": 4},
	&"minyak": {"name": "Minyak 1 L", "cost": 17000, "market": 20000, "life": 0, "weight": 2},
	&"sabun": {"name": "Sabun", "cost": 3500, "market": 4500, "life": 0, "weight": 2},
	&"air": {"name": "Air mineral", "cost": 2500, "market": 4000, "life": 0, "weight": 4},
}

const EVENTS := {
	&"hujan": {"name": "Hujan", "customers": 0.7, "cost": 1.0},
	&"gajian": {"name": "Hari gajian", "customers": 1.4, "cost": 1.0},
	&"pemasok": {"name": "Harga pemasok naik", "customers": 1.0, "cost": 1.25},
}
const EVENT_CHANCE := 0.3
const FIRST_EVENT_DAY := 3

const UPGRADES := {
	&"rak": {"name": "Rak tambahan", "prices": [200000, 350000, 500000]},
	&"kasir_cepat": {"name": "Mesin kasir cepat", "prices": [400000]},
}

const START_CASH := 1000000
const LOAN := 1200000
const LOAN_DAY := 30
const RENT := 40000
const WAGE := 60000

const PRICE_MIN := 100
const PRICE_MAX := 1000000

const SHELF_BASE := 80
const SHELF_UPGRADE := 20
const START_ALLOCATION := 10

const DAY_MINUTES := 720
const BASE_CUSTOMERS := 40
const REPUTATION_BASE_FACTOR := 0.4
const REPUTATION_FACTOR := 0.2
## Menit [awal, akhir) dengan peluang kedatangan dua kali lipat.
const RUSH_HOURS := [[180, 300], [480, 600]]
const RUSH_WEIGHT := 2
const BUY_CHANCE_BASE := 0.8
const BUY_CHANCE_SLOPE := 2.0
const MAX_KINDS := 3
const MAX_UNITS := 2
const PATIENCE := 20

const SERVICE_MINUTES := 8
const FAST_SERVICE_MINUTES := 6
const RESTOCK_MINUTES := 10
const RESTOCK_UNITS := 10

const START_REPUTATION := 3.0
const REPUTATION_MIN := 1.0
const REPUTATION_MAX := 5.0
const REPUTATION_STEP := 0.3
const SCORE_HAPPY := 1
const SCORE_MISSED := -1
const SCORE_LEFT := -2
