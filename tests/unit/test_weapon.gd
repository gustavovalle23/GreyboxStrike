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


func test_sniper_is_inaccurate_without_scope_and_one_shot_body() -> void:
	var w = WeaponState.new()
	w.configure(Weapons.SNIPER)
	check(w.semi_auto)
	check(w.has_scope())
	check(w.spread(0.0, false, false, false) > 10.0 * w.spread(0.0, false, false, true), "sem mira é muito pior")
	check(w.damage >= 100.0, "mata no corpo")


func test_pistol_is_semi_auto_without_scope() -> void:
	var w = WeaponState.new()
	w.configure(Weapons.PISTOL)
	check(w.semi_auto)
	check(not w.has_scope())
	check_near(w.spread(0.0, false, false, false), w.spread(0.0, false, false, true))


func test_spray_pattern_climbs_then_resets_after_a_pause() -> void:
	var w = _rifle()
	w.fire()
	check_eq(w.last_shot_spray(), Vector2.ZERO, "primeiro tiro vai no centro")
	for i in 9:
		w.tick(w.fire_interval)
		w.fire()
	var after_ten: Vector2 = w.last_shot_spray()
	check(after_ten.x > 4.0, "a rajada sobe (%s)" % str(after_ten))
	for i in 10:
		w.tick(w.fire_interval)
		w.fire()
	check(absf(w.last_shot_spray().y - after_ten.y) > 1.0, "depois vai para o lado")
	w.tick(w.spray_reset + 0.01)
	w.fire()
	check_eq(w.last_shot_spray(), Vector2.ZERO, "pausa zera o padrão")


func test_spray_is_always_the_same_and_crouch_reduces_it() -> void:
	var a = _rifle()
	var b = _rifle()
	for i in 15:
		a.fire()
		b.fire()
		a.tick(a.fire_interval)
		b.tick(b.fire_interval)
	check_eq(a.last_shot_spray(), b.last_shot_spray(), "padrão fixo")
	check_near(a.last_shot_spray(true).length(), a.last_shot_spray().length() * WeaponState.CROUCH_SPRAY, 0.0001, "agachado")


func test_sniper_has_no_spray() -> void:
	var w = WeaponState.new()
	w.configure(Weapons.SNIPER)
	check(not w.has_spray())
	w.fire()
	check_eq(w.last_shot_spray(), Vector2.ZERO)
