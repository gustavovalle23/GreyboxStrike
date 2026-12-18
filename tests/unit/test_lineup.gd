extends "res://tests/case.gd"

const Lineup = preload("res://src/core/lineup.gd")


func _count(lineup: Array, team: String, humans_only: bool = false) -> int:
	var n := 0
	for e in lineup:
		if e.team == team and (not humans_only or e.peer != 0):
			n += 1
	return n


func test_only_bots_fill_both_teams() -> void:
	var l := Lineup.build([])
	check_eq(l.size(), 10)
	check_eq(_count(l, "blue"), 5)
	check_eq(_count(l, "red"), 5)
	check_eq(l[4].label, "Zeca")


func test_humans_alternate_teams_and_bots_fill_the_rest() -> void:
	var l := Lineup.build([{"peer": 1, "name": "Host"}, {"peer": 7, "name": "Amigo"}, {"peer": 9, "name": "Outro"}])
	check_eq(l.size(), 10)
	check_eq(_count(l, "blue", true), 2)
	check_eq(_count(l, "red", true), 1)
	check_eq(_count(l, "blue"), 5)
	check_eq(_count(l, "red"), 5)
	check_eq(l[0].id, "p1")
	check_eq(l[0].team, "blue")
	check_eq(l[2].id, "p7")
	check_eq(l[2].team, "red")


func test_humans_come_first_so_they_get_the_first_spawns() -> void:
	var l := Lineup.build([{"peer": 1, "name": "Você"}])
	check_eq(l[0].peer, 1)
	check_eq(l[1].label, "Ana")


func test_ids_are_unique() -> void:
	var humans := []
	for i in 12:
		humans.append({"peer": i + 1, "name": "J%d" % i})
	var l := Lineup.build(humans)
	check_eq(l.size(), 10, "no máximo 10 combatentes")
	var seen := {}
	for e in l:
		check(not seen.has(e.id), "id repetido %s" % e.id)
		seen[e.id] = true
