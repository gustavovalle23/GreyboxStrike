extends "res://src/actors/combatant.gd"

const SPEED_RUN := 5.5
const SPEED_WALK := 2.8
const SPEED_CROUCH := 2.0
const ACCEL := 45.0
const AIR_ACCEL := 8.0
const JUMP_SPEED := 5.0
const CROUCH_EYE := 1.1
const PITCH_LIMIT := 1.5
const BASE_FOV := 80.0
const THROW_SPEED := 15.0
const THROW_LIFT := 2.0
const SPRAY_VIEW_FOLLOW := 0.5
const SPRAY_RECOVER := 14.0
const SPRAY_SETTLE := 0.12
const SPRAY_SMOOTH := 30.0
const InputSetup = preload("res://src/core/input_setup.gd")
const SLOT_ACTIONS := {"slot_primary": "primary", "slot_secondary": "secondary", "slot_he": "he", "slot_flash": "flash"}
const VIEWMODELS := {
	"rifle": [
		[Vector3(0.07, 0.09, 0.55), Vector3(0, 0, -0.1), Color(0.14, 0.14, 0.15)],
		[Vector3(0.05, 0.14, 0.07), Vector3(0, -0.1, 0.05), Color(0.2, 0.17, 0.13)],
		[Vector3(0.05, 0.05, 0.2), Vector3(0, 0.05, -0.05), Color(0.1, 0.1, 0.1)],
		[Vector3(0.06, 0.12, 0.05), Vector3(0, -0.09, -0.15), Color(0.12, 0.12, 0.13)],
	],
	"sniper": [
		[Vector3(0.05, 0.07, 0.42), Vector3(0, -0.02, -0.02), Color(0.2, 0.24, 0.18)],
		[Vector3(0.03, 0.03, 0.45), Vector3(0, -0.01, -0.45), Color(0.1, 0.1, 0.1)],
		[Vector3(0.045, 0.045, 0.2), Vector3(0, 0.045, -0.08), Color(0.08, 0.08, 0.09)],
		[Vector3(0.045, 0.12, 0.05), Vector3(0, -0.1, 0.06), Color(0.2, 0.17, 0.13)],
	],
	"pistol": [
		[Vector3(0.05, 0.07, 0.22), Vector3(0, 0.02, -0.08), Color(0.16, 0.16, 0.17)],
		[Vector3(0.045, 0.13, 0.06), Vector3(0, -0.07, 0.01), Color(0.1, 0.1, 0.1)],
	],
	"he": [
		[Vector3(0.06, 0.075, 0.06), Vector3(0.02, -0.06, -0.05), Color(0.25, 0.35, 0.2)],
		[Vector3(0.02, 0.02, 0.02), Vector3(0.02, -0.015, -0.05), Color(0.6, 0.6, 0.6)],
	],
	"flash": [
		[Vector3(0.055, 0.08, 0.055), Vector3(0.02, -0.06, -0.05), Color(0.62, 0.64, 0.7)],
		[Vector3(0.02, 0.02, 0.02), Vector3(0.02, -0.012, -0.05), Color(0.35, 0.35, 0.35)],
	],
}

var camera: Camera3D
var viewmodel: Node3D
var viewmodel_parts: Node3D
var viewmodel_id := ""
var muzzle_light: OmniLight3D
var pitch := 0.0
var recoil := 0.0
var kick := 0.0
var spray_target := Vector2.ZERO
var spray_view := Vector2.ZERO
var crouching := false
var scoped := false
var camera_height := EYE_HEIGHT
var camera_roll := 0.0
var sensitivity := 0.0025
var rng := RandomNumberGenerator.new()
var ctrl_click_active := false
var is_mac := OS.get_name() == "macOS"


func setup(id: String, team_name: String, label: String, main: Node) -> void:
	super.setup(id, team_name, label, main)
	rng.seed = 1
	camera = Camera3D.new()
	camera.top_level = true
	camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	camera.fov = BASE_FOV
	camera.near = 0.05
	add_child(camera)
	camera.current = true
	viewmodel = Node3D.new()
	viewmodel.position = Vector3(0.22, -0.2, -0.45)
	camera.add_child(viewmodel)
	muzzle_light = OmniLight3D.new()
	muzzle_light.position = Vector3(0, 0, -0.45)
	muzzle_light.light_color = Color(1, 0.8, 0.45)
	muzzle_light.omni_range = 4.0
	muzzle_light.light_energy = 0.0
	viewmodel.add_child(muzzle_light)
	_build_viewmodel(loadout.held_id())


func _build_viewmodel(id: String) -> void:
	viewmodel_id = id
	if viewmodel_parts:
		viewmodel_parts.queue_free()
	viewmodel_parts = Node3D.new()
	viewmodel.add_child(viewmodel_parts)
	for p in VIEWMODELS.get(id, VIEWMODELS.rifle):
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = p[0]
		mesh.mesh = box
		mesh.position = p[1]
		mesh.material_override = _material(p[2])
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		viewmodel_parts.add_child(mesh)


func look(yaw_delta: float, pitch_delta: float) -> void:
	rotate_y(yaw_delta)
	pitch = clampf(pitch + pitch_delta, -PITCH_LIMIT, PITCH_LIMIT)


func look_direction() -> Vector3:
	return -camera.global_basis.z


func _input(event: InputEvent) -> void:
	var fire = InputSetup.ctrl_click_as_fire(event, ctrl_click_active, is_mac)
	if fire == null:
		return
	ctrl_click_active = fire.pressed
	get_viewport().set_input_as_handled()
	Input.parse_input_event(fire)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s := sensitivity * (camera.fov / BASE_FOV)
		look(-event.relative.x * s, -event.relative.y * s)


func _physics_process(delta: float) -> void:
	loadout.tick(delta)
	muzzle_light.light_energy = maxf(0.0, muzzle_light.light_energy - delta * 40.0)
	update_status(delta)
	if not is_alive():
		scoped = false
		return
	if Input.is_action_just_pressed("buy"):
		game.toggle_buy_menu()
	var shopping: bool = game.buy_menu_open()
	for action in SLOT_ACTIONS:
		if Input.is_action_just_pressed(action):
			if shopping:
				game.buy(Weapons.SHOP[SLOT_ACTIONS.keys().find(action)])
			elif loadout.select(SLOT_ACTIONS[action]):
				scoped = false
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
	elif Input.is_action_pressed("walk") or scoped:
		speed = SPEED_WALK
	speed *= speed_factor()
	var accel := ACCEL if is_on_floor() else AIR_ACCEL
	velocity.x = move_toward(velocity.x, wish.x * speed, accel * delta)
	velocity.z = move_toward(velocity.z, wish.z * speed, accel * delta)
	apply_gravity(delta)
	if is_on_floor() and can_act() and Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_SPEED
	move_and_slide()
	if can_act() and not shopping:
		_handle_weapon()
	recoil = move_toward(recoil, 0.0, 2.5 * delta)
	kick = move_toward(kick, 0.0, 0.6 * delta)
	if weapon.since_shot > SPRAY_SETTLE:
		spray_target = spray_target.move_toward(Vector2.ZERO, SPRAY_RECOVER * delta)


func _handle_weapon() -> void:
	if loadout.holding_grenade():
		if Input.is_action_just_pressed("fire"):
			_throw()
		return
	if Input.is_action_just_pressed("aim") and weapon.has_scope():
		scoped = not scoped
	if Input.is_action_just_pressed("reload") and weapon.start_reload():
		scoped = false
	var wants_fire := Input.is_action_just_pressed("fire") if weapon.semi_auto else Input.is_action_pressed("fire")
	if wants_fire:
		if weapon.ammo == 0:
			if weapon.start_reload():
				scoped = false
		else:
			_fire()


func _process(delta: float) -> void:
	if is_alive():
		camera_height = lerpf(camera_height, (CROUCH_EYE if crouching else EYE_HEIGHT) * size, 12.0 * delta)
	else:
		camera_height = lerpf(camera_height, 0.35, 4.0 * delta)
		camera_roll = lerpf(camera_roll, 0.5, 4.0 * delta)
	spray_view = spray_view.lerp(spray_target, minf(1.0, SPRAY_SMOOTH * delta))
	var origin := get_global_transform_interpolated().origin
	var view := Vector3(pitch + recoil + deg_to_rad(spray_view.x), rotation.y - deg_to_rad(spray_view.y), camera_roll)
	camera.global_transform = Transform3D(Basis.from_euler(view), origin + Vector3(0, camera_height, 0))
	camera.fov = weapon.scope_fov if scoped and weapon.has_scope() else BASE_FOV
	if loadout.held_id() != viewmodel_id:
		_build_viewmodel(loadout.held_id())
	viewmodel.visible = is_alive() and not scoped
	var reload_dip := 0.15 if weapon.is_reloading() and not loadout.holding_grenade() else 0.0
	viewmodel.position = Vector3(0.22, -0.2 - reload_dip, -0.45 + kick)
	viewmodel.rotation.x = -reload_dip * 2.0


func moving_ratio() -> float:
	return Vector2(velocity.x, velocity.z).length() / SPEED_RUN


func current_spread() -> float:
	return weapon.spread(moving_ratio(), crouching, not is_on_floor(), scoped)


func shows_crosshair() -> bool:
	return is_alive() and (loadout.holding_grenade() or not weapon.has_scope())


func _fire() -> void:
	var s := current_spread()
	if not weapon.fire():
		return
	var off: Vector2 = weapon.last_shot_spray(crouching)
	var aim := Basis.from_euler(Vector3(pitch + recoil + deg_to_rad(off.x), rotation.y - deg_to_rad(off.y), 0))
	var dir := -aim.z + aim.x * rng.randf_range(-s, s) + aim.y * rng.randf_range(-s, s)
	spray_target = off * SPRAY_VIEW_FOLLOW
	var cam_basis := camera.global_basis
	game.shoot(self, camera.global_position, dir.normalized(), viewmodel.global_position - cam_basis.z * 0.5)
	recoil += deg_to_rad(weapon.recoil_kick)
	kick = 0.06
	muzzle_light.light_energy = 3.0


func _throw() -> void:
	var kind: String = loadout.use_grenade()
	if kind == "":
		return
	var cam_basis := camera.global_basis
	var origin := camera.global_position - cam_basis.z * 0.5
	var vel := -cam_basis.z * THROW_SPEED + Vector3.UP * THROW_LIFT + velocity * 0.4
	game.throw_grenade(self, kind, origin, vel)
	kick = 0.1


func die() -> void:
	super.die()
	scoped = false


func respawn(pos: Vector3, yaw: float) -> void:
	super.respawn(pos, yaw)
	pitch = 0.0
	recoil = 0.0
	spray_target = Vector2.ZERO
	spray_view = Vector2.ZERO
	scoped = false
	camera_height = EYE_HEIGHT
	camera_roll = 0.0
