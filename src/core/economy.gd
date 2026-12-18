extends RefCounted

const Weapons = preload("res://content/weapons.gd")

const START_MONEY := 800
const MAX_MONEY := 16000
const WIN_REWARD := 3000
const TIE_REWARD := 1800
const LOSS_BASE := 1400
const LOSS_STEP := 500
const LOSS_MAX := 3400

var money := {}
var loss_streak := {"blue": 0, "red": 0}


func reset(ids: Array) -> void:
	money.clear()
	for id in ids:
		money[id] = START_MONEY
	loss_streak = {"blue": 0, "red": 0}


func balance(id: String) -> int:
	return money.get(id, 0)


func earn(id: String, amount: int) -> void:
	money[id] = clampi(balance(id) + amount, 0, MAX_MONEY)


func spend(id: String, price: int) -> bool:
	if balance(id) < price:
		return false
	money[id] = balance(id) - price
	return true


func price(item: String) -> int:
	return Weapons.ALL[item].price


func reward_for_kill(id: String, weapon_id: String) -> int:
	var amount: int = Weapons.ALL.get(weapon_id, {}).get("kill_reward", 300)
	earn(id, amount)
	return amount


func loss_bonus(team: String) -> int:
	return mini(LOSS_BASE + LOSS_STEP * loss_streak[team], LOSS_MAX)


func round_end(winner: String, roster: Dictionary) -> void:
	var pay := {}
	for team in loss_streak:
		if winner == "":
			pay[team] = TIE_REWARD
		elif team == winner:
			pay[team] = WIN_REWARD
		else:
			pay[team] = loss_bonus(team)
	for team in loss_streak:
		if winner == "":
			continue
		loss_streak[team] = 0 if team == winner else loss_streak[team] + 1
	for id in roster:
		earn(id, pay[roster[id]])
