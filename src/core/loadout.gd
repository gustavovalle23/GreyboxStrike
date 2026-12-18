extends RefCounted

const WeaponState = preload("res://src/core/weapon_state.gd")
const Weapons = preload("res://content/weapons.gd")

var primary = null
var secondary = null
var grenades := {"he": 0, "flash": 0}
var slot := "secondary"


func _init() -> void:
	secondary = make_gun("pistol")


static func make_gun(id: String):
	var w = WeaponState.new()
	w.configure(Weapons.ALL[id])
	return w


func gun():
	if slot == "primary" and primary != null:
		return primary
	return secondary


func holding_grenade() -> bool:
	return slot in Weapons.GRENADES


func held_id() -> String:
	return slot if holding_grenade() else gun().id


func primary_id() -> String:
	return primary.id if primary != null else ""


func can_take(id: String) -> bool:
	var def: Dictionary = Weapons.ALL.get(id, {})
	if def.is_empty():
		return false
	if def.slot == "grenade":
		return grenades[id] < def.max_carry
	if def.slot == "primary":
		return primary_id() != id
	return false


func give(id: String) -> bool:
	if not can_take(id):
		return false
	var def: Dictionary = Weapons.ALL[id]
	if def.slot == "grenade":
		grenades[id] += 1
	else:
		primary = make_gun(id)
		slot = "primary"
	return true


func select(target: String) -> bool:
	if target == slot:
		return false
	if target == "primary" and primary == null:
		return false
	if target in Weapons.GRENADES and grenades[target] == 0:
		return false
	if target != "primary" and target != "secondary" and not target in Weapons.GRENADES:
		return false
	slot = target
	return true


func best_gun_slot() -> String:
	return "primary" if primary != null else "secondary"


func use_grenade() -> String:
	if not holding_grenade() or grenades[slot] == 0:
		return ""
	var kind := slot
	grenades[kind] -= 1
	if grenades[kind] == 0:
		slot = best_gun_slot()
	return kind


func tick(dt: float) -> void:
	secondary.tick(dt)
	if primary != null:
		primary.tick(dt)


func refill() -> void:
	secondary.refill()
	if primary != null:
		primary.refill()
	if holding_grenade() and grenades[slot] == 0:
		slot = best_gun_slot()


func lose_all() -> void:
	primary = null
	grenades = {"he": 0, "flash": 0}
	slot = "secondary"


func apply(primary_name: String, he: int, flash: int) -> void:
	if primary_name == "":
		primary = null
	elif primary_id() != primary_name:
		primary = make_gun(primary_name)
	grenades = {"he": he, "flash": flash}
	if slot == "primary" and primary == null:
		slot = "secondary"
	if holding_grenade() and grenades[slot] == 0:
		slot = best_gun_slot()
