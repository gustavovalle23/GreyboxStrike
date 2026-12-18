extends "res://tests/case.gd"

const Snapshot = preload("res://src/net/snapshot.gd")
const RoundRules = preload("res://src/core/round_rules.gd")


func test_rules_round_trip() -> void:
	var host = RoundRules.new()
	host.start_round({"a": "blue", "b": "red"})
	host.tick(host.freeze_time + 0.1)
	host.kill("b")
	var client = RoundRules.new()
	var packed := Snapshot.pack_rules(host)
	Snapshot.unpack_rules(packed, client)
	check_eq(client.phase, host.phase)
	check_eq(client.round_number, 1)
	check_eq(Snapshot.round_of(packed), 1)
	check_eq(client.score.blue, 1)
	check_eq(client.winner, "blue")
	check_near(client.time_left, host.time_left)


func test_actor_round_trip() -> void:
	var a := Snapshot.unpack_actor(Snapshot.pack_actor("p2", Vector3(1, 2, 3), 0.5, 40.0, 1.2, 3, 1, 2500, "sniper"))
	check_eq(a.id, "p2")
	check_eq(a.pos, Vector3(1, 2, 3))
	check_near(a.hp, 40.0)
	check_near(a.size, 1.2)
	check_eq(a.kills, 3)
	check_eq(a.deaths, 1)
	check_eq(a.money, 2500)
	check_eq(a.weapon, "sniper")
