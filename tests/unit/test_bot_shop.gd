extends "res://tests/case.gd"

const BotShop = preload("res://src/ai/bot_shop.gd")


func test_poor_bot_saves_or_buys_utility() -> void:
	check_eq(BotShop.plan(800, "", false, 0.9, 0.9), [])
	check_eq(BotShop.plan(800, "", false, 0.1, 0.1), ["he", "flash"])


func test_rich_bot_buys_rifle_or_sniper() -> void:
	check_eq(BotShop.plan(3000, "", false, 0.9, 0.9), ["rifle"])
	check_eq(BotShop.plan(5000, "", true, 0.9, 0.9), ["sniper"])
	check_eq(BotShop.plan(4700, "", true, 0.9, 0.9), ["rifle"], "precisão sem sobra vira fuzil")


func test_armed_bot_only_buys_grenades() -> void:
	check_eq(BotShop.plan(9000, "rifle", true, 0.1, 0.9), ["he"])
