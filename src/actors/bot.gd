extends "res://src/actors/combatant.gd"

const BotBrain = preload("res://src/ai/bot_brain.gd")

const SPEED := 4.2
const ACCEL := 30.0
const TURN_SPEED := 9.0
const SIGHT_INTERVAL := 0.1
const FIRE_CONE := 0.12
const STRAFE_SPEED := 2.2

var brain
var target: Node
var sight_left := 0.0
var aim_point := Vector3.ZERO
var aim_error := 0.0
var rng := RandomNumberGenerator.new()


func setup_brain(waypoints, map: Dictionary, seed_value: int) -> void:
	var enemy := "red" if team == "blue" else "blue"
	brain = BotBrain.new(waypoints, map.lane_nodes, map.base_nodes[enemy], seed_value)
	rng.seed = seed_value * 7 + 3
	build_body_visual()


func respawn(pos: Vector3, yaw: float) -> void:
	super.respawn(pos, yaw)
	target = null
	if brain:
		brain.reset(pos)


func _physics_process(delta: float) -> void:
	weapon.tick(delta)
	update_growth(delta)
	if not is_alive():
		return
	sight_left -= delta
	if sight_left <= 0.0:
		sight_left = SIGHT_INTERVAL
		target = game.visible_enemy(self) if can_act() else null
	if target and not target.is_alive():
		target = null
	var seen := target != null
	var decision: Dictionary = brain.think(delta, global_position, seen, target.chest_position() if seen else Vector3.ZERO)
	var desired := Vector3.ZERO
	if can_act() and decision.move != null:
		var to: Vector3 = decision.move - global_position
		to.y = 0
		if to.length() > 0.05:
			desired = to.normalized() * SPEED * speed_factor()
	elif can_act() and decision.get("strafe", 0) != 0:
		desired = global_basis.x * STRAFE_SPEED * speed_factor() * decision.strafe
	aim_error = decision.get("error", brain.aim_error)
	velocity.x = move_toward(velocity.x, desired.x, ACCEL * delta)
	velocity.z = move_toward(velocity.z, desired.z, ACCEL * delta)
	apply_gravity(delta)
	move_and_slide()
	aim_point = decision.aim
	var flat_aim := aim_point - global_position
	if Vector2(flat_aim.x, flat_aim.z).length() > 0.1:
		var yaw := atan2(-flat_aim.x, -flat_aim.z)
		rotation.y = lerp_angle(rotation.y, yaw, minf(1.0, TURN_SPEED * delta))
	if can_act() and decision.fire:
		_try_fire()
	elif weapon.ammo < weapon.magazine_size / 3 and not seen:
		weapon.start_reload()


func _try_fire() -> void:
	if weapon.ammo == 0:
		weapon.start_reload()
		return
	var to_target := (aim_point - eye_position()).normalized()
	if forward().dot(Vector3(to_target.x, 0, to_target.z).normalized()) < cos(FIRE_CONE):
		return
	if not weapon.can_fire():
		return
	var s: float = weapon.spread(0.0, false, false) + aim_error
	weapon.fire()
	var b := global_basis
	var dir := to_target + b.x * rng.randf_range(-s, s) + b.y * rng.randf_range(-s, s)
	game.shoot(self, eye_position(), dir.normalized(), global_position + Vector3(0, 1.2 * size, 0) + forward() * 0.8)
