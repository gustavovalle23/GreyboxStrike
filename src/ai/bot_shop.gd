extends RefCounted

const Weapons = preload("res://content/weapons.gd")

const SNIPER_SPARE := 300


static func plan(money: int, primary_id: String, prefers_sniper: bool, he_roll: float, flash_roll: float) -> Array:
	var items := []
	var left := money
	if primary_id == "":
		var sniper: int = Weapons.SNIPER.price
		var rifle: int = Weapons.RIFLE.price
		if prefers_sniper and left >= sniper + SNIPER_SPARE:
			items.append("sniper")
			left -= sniper
		elif left >= rifle:
			items.append("rifle")
			left -= rifle
	if left >= Weapons.HE.price and he_roll < 0.5:
		items.append("he")
		left -= Weapons.HE.price
	if left >= Weapons.FLASH.price and flash_roll < 0.4:
		items.append("flash")
	return items
