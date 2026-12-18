extends "res://tests/case.gd"

const Flash = preload("res://src/core/flash.gd")


func test_looking_at_it_blinds_fully_and_behind_barely() -> void:
	var eye := Vector3.ZERO
	var burst := Vector3(0, 0, -5)
	var facing_it: float = Flash.blind_time(eye, Vector3.FORWARD, burst, 24.0, 3.5, true)
	var side: float = Flash.blind_time(eye, Vector3.RIGHT, burst, 24.0, 3.5, true)
	var behind: float = Flash.blind_time(eye, Vector3.BACK, burst, 24.0, 3.5, true)
	check(facing_it > 3.0, "de frente quase 3,5 s")
	check(side < facing_it and side > behind, "de lado no meio")
	check(behind > 0.0 and behind < 1.0, "de costas pouco")


func test_walls_and_distance_protect() -> void:
	check_near(Flash.blind_time(Vector3.ZERO, Vector3.FORWARD, Vector3(0, 0, -5), 24.0, 3.5, false), 0.0)
	check_near(Flash.blind_time(Vector3.ZERO, Vector3.FORWARD, Vector3(0, 0, -30), 24.0, 3.5, true), 0.0)
	var near: float = Flash.blind_time(Vector3.ZERO, Vector3.FORWARD, Vector3(0, 0, -3), 24.0, 3.5, true)
	var far: float = Flash.blind_time(Vector3.ZERO, Vector3.FORWARD, Vector3(0, 0, -20), 24.0, 3.5, true)
	check(far < near, "longe cega menos")
