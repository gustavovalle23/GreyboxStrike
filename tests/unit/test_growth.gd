extends "res://tests/case.gd"

const Growth = preload("res://src/core/growth.gd")


func test_first_two_kills_are_free() -> void:
	var g = Growth.new()
	g.add_kill()
	g.add_kill()
	check_near(g.target_size(), 1.0)


func test_grows_in_steps_and_caps() -> void:
	var g = Growth.new()
	var expected := [1.0, 1.0, 1.0, 1.2, 1.35, 1.5, 1.5, 1.5]
	for i in expected.size():
		check_near(g.target_size(), expected[i], 0.0001, "%d abates" % i)
		g.add_kill()


func test_reset_returns_to_normal_size() -> void:
	var g = Growth.new()
	for i in 5:
		g.add_kill()
	g.reset()
	check_eq(g.level(), 0)
	check_near(g.target_size(), 1.0)


func test_bigger_is_slower() -> void:
	check_near(Growth.speed_factor(1.0), 1.0)
	check(Growth.speed_factor(1.2) < 1.0, "1.2× mais lento")
	check_near(Growth.speed_factor(1.5), 0.7)
