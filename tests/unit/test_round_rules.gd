extends "res://tests/case.gd"

const RoundRules = preload("res://src/core/round_rules.gd")

const ROSTER := {"a": "blue", "b": "blue", "x": "red"}


func _live():
	var r = RoundRules.new()
	r.start_round(ROSTER)
	check_eq(r.tick(r.freeze_time + 0.01), "live")
	return r


func test_freeze_blocks_movement_then_goes_live() -> void:
	var r = RoundRules.new()
	r.start_round(ROSTER)
	check(not r.can_move(), "congelado no início")
	check_eq(r.tick(1.0), "")
	check_eq(r.tick(r.freeze_time), "live")
	check(r.can_move())


func test_eliminating_a_team_ends_the_round() -> void:
	var r = _live()
	check_eq(r.kill("a"), "")
	check_eq(r.kill("a"), "", "mesma morte duas vezes")
	check_eq(r.kill("x"), "round_over")
	check_eq(r.winner, "blue")
	check_eq(r.score.blue, 1)


func test_timeout_goes_to_the_team_with_more_players() -> void:
	var r = _live()
	check_eq(r.tick(r.round_time + 1.0), "round_over")
	check_eq(r.winner, "blue")
	var tie = RoundRules.new()
	tie.start_round({"a": "blue", "x": "red"})
	tie.tick(tie.freeze_time + 0.01)
	tie.tick(tie.round_time + 1.0)
	check_eq(tie.winner, "", "empate não pontua")
	check_eq(tie.score.blue + tie.score.red, 0)


func test_match_ends_at_rounds_to_win() -> void:
	var r = RoundRules.new()
	r.rounds_to_win = 2
	for i in 2:
		r.start_round(ROSTER)
		r.tick(r.freeze_time + 0.01)
		r.kill("x")
	check_eq(r.tick(r.post_round_time + 0.01), "match_over")
	check_eq(r.match_winner(), "blue")
	check_eq(r.tick(r.match_over_time + 0.01), "restart")
	r.reset_match()
	check_eq(r.score.blue, 0)


func test_next_round_after_post_round_time() -> void:
	var r = _live()
	r.kill("x")
	check_eq(r.tick(r.post_round_time + 0.01), "next")
