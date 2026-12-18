extends RefCounted

const FACING_FULL := 0.5
const FACING_SIDE := -0.2
const SIDE_FACTOR := 0.5
const BEHIND_FACTOR := 0.15


static func blind_time(eye: Vector3, facing: Vector3, burst: Vector3, radius: float, blind_max: float, line_of_sight: bool) -> float:
	var to := burst - eye
	var d := to.length()
	if not line_of_sight or d > radius:
		return 0.0
	var look := 1.0 if d < 0.01 else facing.normalized().dot(to / d)
	var factor := BEHIND_FACTOR
	if look >= FACING_FULL:
		factor = 1.0
	elif look >= FACING_SIDE:
		factor = SIDE_FACTOR
	var falloff := 1.0 - 0.6 * (d / radius) * (d / radius)
	return blind_max * factor * falloff
