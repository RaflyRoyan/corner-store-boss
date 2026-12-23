class_name ShopState
extends RefCounted
## Seluruh keadaan permainan yang bertahan dari hari ke hari.

var day := 1
var cash := Balance.START_CASH
var arrears := 0
var reputation := Balance.START_REPUTATION
var prices := {}
var inventory := Inventory.new()
var has_employee := false
var hire_tomorrow := false
var tasks := {&"pemilik": &"kasir", &"karyawan": &"rak"}
var upgrades := {&"rak": 0, &"kasir_cepat": 0}
## Kejadian: {id, item}. id kosong berarti tidak ada kejadian.
var event := {"id": &"", "item": &""}
var next_event := {"id": &"", "item": &""}
var loan_paid := false
var rng := RandomNumberGenerator.new()
var last_report := {}


static func new_game(game_seed: int) -> ShopState:
	var state := ShopState.new()
	state.rng.seed = game_seed
	for id in Balance.ITEMS:
		state.prices[id] = Balance.ITEMS[id].market
	return state


func shelf_capacity() -> int:
	return Balance.SHELF_BASE + Balance.SHELF_UPGRADE * upgrades[&"rak"]


func service_minutes() -> int:
	return Balance.FAST_SERVICE_MINUTES if upgrades[&"kasir_cepat"] > 0 else Balance.SERVICE_MINUTES


func workers() -> Array[StringName]:
	var list: Array[StringName] = [&"pemilik"]
	if has_employee:
		list.append(&"karyawan")
	return list


## Uang masuk melunasi tunggakan lebih dulu.
func receive_cash(amount: int) -> void:
	var paid := mini(amount, arrears)
	arrears -= paid
	cash += amount - paid


## Kekurangan uang menjadi tunggakan.
func charge(amount: int) -> void:
	var paid := mini(amount, cash)
	cash -= paid
	arrears += amount - paid
