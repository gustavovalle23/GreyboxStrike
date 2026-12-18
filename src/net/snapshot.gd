extends RefCounted


static func pack_rules(rules) -> Array:
	return [rules.phase, rules.phase_timer, rules.time_left, rules.round_number, rules.score.blue, rules.score.red, rules.winner]


static func round_of(packed_rules: Array) -> int:
	return packed_rules[3]


static func unpack_rules(data: Array, rules) -> void:
	rules.phase = data[0]
	rules.phase_timer = data[1]
	rules.time_left = data[2]
	rules.round_number = data[3]
	rules.score = {"blue": data[4], "red": data[5]}
	rules.winner = data[6]


static func pack_actor(id: String, pos: Vector3, yaw: float, hp: float, size: float, kills: int, deaths: int, money: int, weapon: String) -> Array:
	return [id, pos, yaw, hp, size, kills, deaths, money, weapon]


static func unpack_actor(data: Array) -> Dictionary:
	return {"id": data[0], "pos": data[1], "yaw": data[2], "hp": data[3], "size": data[4], "kills": data[5], "deaths": data[6], "money": data[7], "weapon": data[8]}
