extends "res://tests/case.gd"

const Economy = preload("res://src/core/economy.gd")


func test_start_money_and_spending() -> void:
	var e = Economy.new()
	e.reset(["a", "b"])
	check_eq(e.balance("a"), Economy.START_MONEY)
	check(not e.spend("a", e.price("rifle")), "não tem dinheiro para o fuzil")
	check(e.spend("a", e.price("he")))
	check_eq(e.balance("a"), Economy.START_MONEY - 300)


func test_round_rewards_and_loss_streak() -> void:
	var e = Economy.new()
	var roster := {"a": "blue", "b": "red"}
	e.reset(roster.keys())
	e.round_end("blue", roster)
	check_eq(e.balance("a"), 800 + Economy.WIN_REWARD)
	check_eq(e.balance("b"), 800 + Economy.LOSS_BASE)
	e.round_end("blue", roster)
	check_eq(e.balance("b"), 800 + Economy.LOSS_BASE * 2 + Economy.LOSS_STEP)
	for i in 10:
		e.round_end("blue", roster)
	check_eq(e.loss_bonus("red"), Economy.LOSS_MAX)
	e.round_end("red", roster)
	check_eq(e.loss_streak.red, 0)
	check_eq(e.loss_bonus("blue"), Economy.LOSS_BASE + Economy.LOSS_STEP)


func test_money_is_capped_and_kill_rewards_depend_on_weapon() -> void:
	var e = Economy.new()
	e.reset(["a"])
	check_eq(e.reward_for_kill("a", "sniper"), 100)
	check_eq(e.reward_for_kill("a", "rifle"), 300)
	e.earn("a", 999999)
	check_eq(e.balance("a"), Economy.MAX_MONEY)
