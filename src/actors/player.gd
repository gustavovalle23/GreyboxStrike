extends "res://src/actors/combatant.gd"

const SPEED_RUN := 5.5
const SPEED_WALK := 2.8
const SPEED_CROUCH := 2.0
const ACCEL := 45.0
const AIR_ACCEL := 8.0
const JUMP_SPEED := 5.0
const CROUCH_EYE := 1.1
const PITCH_LIMIT := 1.5

var camera: Camera3D
var viewmodel: Node3D
var muzzle_light: OmniLight3D
var pitch := 0.0
var recoil := 0.0
var kick := 0.0
var crouching := false
var sensitivity := 0.0025
var rng := RandomNumberGenerator.new()


func setup(id: String, team_name: String, label: String, main: Node) -> void:
	super.setup(id, team_name, label, main)
	rng.seed = 1
	camera = Camera3D.new()
	camera.position.y = EYE_HEIGHT
	camera.fov = 80.0
	camera.near = 0.05
	add_child(camera)
	camera.current = true
	_build_viewmodel()


func _build_viewmodel() -> void:
	viewmodel = Node3D.new()
	viewmodel.position = Vector3(0.22, -0.2, -0.45)
	camera.add_child(viewmodel)
	var parts := [
		[Vector3(0.07, 0.09, 0.55), Vector3(0, 0, -0.1), Color(0.14, 0.14, 0.15)],
		[Vector3(0.05, 0.14, 0.07), Vector3(0, -0.1, 0.05), Color(0.2, 0.17, 0.13)],
		[Vector3(0.05, 0.05, 0.2), Vector3(0, 0.05, -0.05), Color(0.1, 0.1, 0.1)],
		[Vector3(0.06, 0.12, 0.05), Vector3(0, -0.09, -0.15), Color(0.12, 0.12, 0.13)],
	]
	for p in parts:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = p[0]
		mesh.mesh = box
		mesh.position = p[1]
		mesh.material_override = _material(p[2])
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		viewmodel.add_child(mesh)
	muzzle_light = OmniLight3D.new()
	muzzle_light.position = Vector3(0, 0, -0.45)
	muzzle_light.light_color = Color(1, 0.8, 0.45)
	muzzle_light.omni_range = 4.0
	muzzle_light.light_energy = 0.0
	viewmodel.add_child(muzzle_light)


func look(yaw_delta: float, pitch_delta: float) -> void:
	rotate_y(yaw_delta)
	pitch = clampf(pitch + pitch_delta, -PITCH_LIMIT, PITCH_LIMIT)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look(-event.relative.x * sensitivity, -event.relative.y * sensitivity)


func _physics_process(delta: float) -> void:
	weapon.tick(delta)
	muzzle_light.light_energy = maxf(0.0, muzzle_light.light_energy - delta * 40.0)
	update_growth(delta)
	if not is_alive():
		camera.position.y = lerpf(camera.position.y, 0.35, 4.0 * delta)
		camera.rotation.z = lerpf(camera.rotation.z, 0.5, 4.0 * delta)
		return
	var wish := Vector3.ZERO
	if can_act():
		var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		wish = global_basis * Vector3(iv.x, 0, iv.y)
		wish.y = 0
		wish = wish.normalized() * minf(1.0, iv.length())
	crouching = can_act() and Input.is_action_pressed("crouch")
	var speed := SPEED_RUN
	if crouching:
		speed = SPEED_CROUCH
	elif Input.is_action_pressed("walk"):
		speed = SPEED_WALK
	speed *= speed_factor()
	var accel := ACCEL if is_on_floor() else AIR_ACCEL
	velocity.x = move_toward(velocity.x, wish.x * speed, accel * delta)
	velocity.z = move_toward(velocity.z, wish.z * speed, accel * delta)
	apply_gravity(delta)
	if is_on_floor() and can_act() and Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_SPEED
	move_and_slide()
	if can_act():
		if Input.is_action_just_pressed("reload"):
			weapon.start_reload()
		if Input.is_action_pressed("fire"):
			if weapon.ammo == 0:
				weapon.start_reload()
			else:
				_fire()
	recoil = move_toward(recoil, 0.0, 2.5 * delta)
	kick = move_toward(kick, 0.0, 0.6 * delta)
	camera.position.y = lerpf(camera.position.y, (CROUCH_EYE if crouching else EYE_HEIGHT) * size, 12.0 * delta)
	camera.rotation = Vector3(pitch + recoil, 0, 0)
	var reload_dip := 0.15 if weapon.is_reloading() else 0.0
	viewmodel.position = Vector3(0.22, -0.2 - reload_dip, -0.45 + kick)
	viewmodel.rotation.x = -reload_dip * 2.0


func moving_ratio() -> float:
	return Vector2(velocity.x, velocity.z).length() / SPEED_RUN


func current_spread() -> float:
	return weapon.spread(moving_ratio(), crouching, not is_on_floor())


func _fire() -> void:
	var s := current_spread()
	if not weapon.fire():
		return
	var cam_basis := camera.global_basis
	var dir := -cam_basis.z + cam_basis.x * rng.randf_range(-s, s) + cam_basis.y * rng.randf_range(-s, s)
	game.shoot(self, camera.global_position, dir.normalized(), viewmodel.global_position - cam_basis.z * 0.5)
	recoil += deg_to_rad(weapon.recoil_kick)
	kick = 0.06
	muzzle_light.light_energy = 3.0


func die() -> void:
	super.die()
	viewmodel.visible = false


func respawn(pos: Vector3, yaw: float) -> void:
	super.respawn(pos, yaw)
	pitch = 0.0
	recoil = 0.0
	camera.position.y = EYE_HEIGHT
	camera.rotation = Vector3.ZERO
	viewmodel.visible = true
