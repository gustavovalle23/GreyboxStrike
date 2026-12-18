extends RefCounted

const ZONE_MULTIPLIER := {"head": 4.0, "body": 1.0, "legs": 0.75}

var max_hp := 100.0
var hp := 100.0


func damage(amount: float, zone: String = "body") -> float:
	if is_dead():
		return 0.0
	var dealt := minf(hp, amount * ZONE_MULTIPLIER.get(zone, 1.0))
	hp -= dealt
	return dealt


func is_dead() -> bool:
	return hp <= 0.0


func reset() -> void:
	hp = max_hp
