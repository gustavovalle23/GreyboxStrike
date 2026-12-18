extends "res://tests/case.gd"

const Health = preload("res://src/core/health.gd")


func test_body_shots_take_four_rifle_hits() -> void:
	var h = Health.new()
	for i in 3:
		h.damage(30.0)
	check(not h.is_dead(), "vivo depois de 3 tiros no corpo")
	h.damage(30.0)
	check(h.is_dead(), "morto no 4º tiro")


func test_headshot_kills_in_one() -> void:
	var h = Health.new()
	check_near(h.damage(30.0, "head"), 100.0, 0.001, "dano real limitado à vida")
	check(h.is_dead())


func test_legs_deal_less_and_dead_takes_nothing() -> void:
	var h = Health.new()
	check_near(h.damage(30.0, "legs"), 22.5)
	h.damage(1000.0)
	check_near(h.damage(30.0), 0.0, 0.001, "morto não recebe dano")
	h.reset()
	check_near(h.hp, 100.0)
