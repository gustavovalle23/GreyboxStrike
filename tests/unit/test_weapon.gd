extends "res://tests/case.gd"

const WeaponState = preload("res://src/core/weapon_state.gd")
const Weapons = preload("res://content/weapons.gd")


func _rifle():
	var w = WeaponState.new()
	w.configure(Weapons.RIFLE)
	return w


func test_fire_rate_limits_shots() -> void:
	var w = _rifle()
	check(w.fire(), "primeiro tiro")
	check(not w.fire(), "sem esperar o intervalo")
	w.tick(0.1)
	check(w.fire(), "depois do intervalo")
	check_eq(w.ammo, 28)


func test_reload_moves_ammo_from_reserve() -> void:
	var w = _rifle()
	for i in 10:
		w.fire()
		w.tick(0.1)
	check_eq(w.ammo, 20)
	check(w.start_reload())
	check(not w.fire(), "não atira recarregando")
	w.tick(w.reload_time + 0.01)
	check_eq(w.ammo, 30)
	check_eq(w.reserve, 80)


func test_reload_refused_when_full_or_empty_reserve() -> void:
	var w = _rifle()
	check(not w.start_reload(), "pente cheio")
	w.reserve = 0
	w.ammo = 5
	check(not w.start_reload(), "sem reserva")


func test_spread_grows_while_spraying_and_recovers() -> void:
	var w = _rifle()
	var still: float = w.spread(0.0, false, false)
	for i in 5:
		w.fire()
		w.tick(0.1)
	check(w.spread(0.0, false, false) > still, "rajada abre a mira")
	w.tick(2.0)
	check_near(w.spread(0.0, false, false), still, 0.0001, "mira volta")
	check(w.spread(1.0, false, false) > still, "andar abre a mira")
	check(w.spread(0.0, true, false) < still, "agachado fecha a mira")
