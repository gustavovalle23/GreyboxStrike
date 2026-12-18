extends "res://tests/case.gd"

const InputSetup = preload("res://src/core/input_setup.gd")


func _right(pressed: bool, ctrl: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_RIGHT
	e.pressed = pressed
	e.ctrl_pressed = ctrl
	return e


func test_ctrl_click_on_mac_becomes_fire() -> void:
	var down = InputSetup.ctrl_click_as_fire(_right(true, true), false, true)
	check(down != null, "Ctrl+clique vira tiro")
	check_eq(down.button_index, MOUSE_BUTTON_LEFT)
	check(down.pressed)
	var up = InputSetup.ctrl_click_as_fire(_right(false, false), true, true)
	check(up != null and not up.pressed, "soltar mesmo sem Ctrl encerra o tiro")


func test_plain_right_click_still_aims() -> void:
	check(InputSetup.ctrl_click_as_fire(_right(true, false), false, true) == null, "botão direito sem Ctrl")
	check(InputSetup.ctrl_click_as_fire(_right(false, false), false, true) == null, "soltar luneta")


func test_other_systems_are_untouched() -> void:
	check(InputSetup.ctrl_click_as_fire(_right(true, true), false, false) == null)
