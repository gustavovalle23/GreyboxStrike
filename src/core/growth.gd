extends RefCounted

const FREE_KILLS := 2
const STEPS := [1.0, 1.2, 1.35, 1.5]
const SPEED_LOSS_PER_SIZE := 0.6

var round_kills := 0


func add_kill() -> void:
	round_kills += 1


func reset() -> void:
	round_kills = 0


func level() -> int:
	return clampi(round_kills - FREE_KILLS, 0, STEPS.size() - 1)


func target_size() -> float:
	return STEPS[level()]


static func speed_factor(size: float) -> float:
	return 1.0 - (size - 1.0) * SPEED_LOSS_PER_SIZE
