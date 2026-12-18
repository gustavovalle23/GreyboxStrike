extends "res://tests/case.gd"

const Loadout = preload("res://src/core/loadout.gd")


func test_starts_with_pistol_only() -> void:
	var l = Loadout.new()
	check_eq(l.gun().id, "pistol")
	check_eq(l.primary_id(), "")
	check(not l.select("primary"), "sem primária")
	check(not l.select("he"), "sem granada")


func test_buying_a_primary_equips_it_and_replaces_the_old() -> void:
	var l = Loadout.new()
	check(l.give("rifle"))
	check_eq(l.gun().id, "rifle")
	check(not l.give("rifle"), "não compra a mesma arma")
	check(l.give("sniper"))
	check_eq(l.primary_id(), "sniper")
	check(l.select("secondary"))
	check_eq(l.gun().id, "pistol")


func test_grenade_limits_and_throwing() -> void:
	var l = Loadout.new()
	check(l.give("he"))
	check(not l.give("he"), "uma explosiva")
	check(l.give("flash"))
	check(l.give("flash"))
	check(not l.give("flash"), "duas de luz")
	check(l.select("flash"))
	check(l.holding_grenade())
	check_eq(l.use_grenade(), "flash")
	check_eq(l.slot, "flash", "ainda tem uma")
	check_eq(l.use_grenade(), "flash")
	check_eq(l.slot, "secondary", "volta para a arma")
	check_eq(l.use_grenade(), "")


func test_death_keeps_only_the_pistol() -> void:
	var l = Loadout.new()
	l.give("rifle")
	l.give("he")
	l.lose_all()
	check_eq(l.primary_id(), "")
	check_eq(l.grenades.he, 0)
	check_eq(l.gun().id, "pistol")


func test_apply_from_network_keeps_ammo_of_same_gun() -> void:
	var l = Loadout.new()
	l.give("rifle")
	l.primary.ammo = 7
	l.apply("rifle", 1, 0)
	check_eq(l.primary.ammo, 7)
	l.apply("sniper", 0, 2)
	check_eq(l.primary.ammo, 5)
	check_eq(l.grenades.flash, 2)
	l.apply("", 0, 0)
	check_eq(l.gun().id, "pistol")
