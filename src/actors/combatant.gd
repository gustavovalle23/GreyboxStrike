extends CharacterBody3D

const Health = preload("res://src/core/health.gd")
const WeaponState = preload("res://src/core/weapon_state.gd")
const Weapons = preload("res://content/weapons.gd")
const Growth = preload("res://src/core/growth.gd")

const LAYER_WORLD := 1
const LAYER_ACTORS := 2
const EYE_HEIGHT := 1.6
const CHEST_HEIGHT := 1.15
const HEAD_SHAPE := 1
const LEGS_HEIGHT := 0.6
const GRAVITY := 14.0
const BODY_RADIUS := 0.4
const BODY_HEIGHT := 1.45
const HEAD_RADIUS := 0.21
const HEAD_Y := 1.63
const GROW_LIFT := 0.05
const TEAM_COLORS := {"blue": Color(0.25, 0.45, 0.85), "red": Color(0.85, 0.3, 0.25)}

var actor_id := ""
var team := ""
var display_name := ""
var health = Health.new()
var weapon = WeaponState.new()
var game: Node
var frozen := true
var kills := 0
var deaths := 0
var visual: Node3D
var peer := 0
var down := false
var growth = Growth.new()
var size := 1.0
var body_capsule: CapsuleShape3D
var body_shape: CollisionShape3D
var head_sphere: SphereShape3D
var head_shape: CollisionShape3D


func setup(id: String, team_name: String, label: String, main: Node) -> void:
	actor_id = id
	team = team_name
	display_name = label
	game = main
	name = id
	weapon.configure(Weapons.RIFLE)
	collision_layer = LAYER_ACTORS
	collision_mask = LAYER_WORLD | LAYER_ACTORS
	floor_snap_length = 0.3
	body_shape = CollisionShape3D.new()
	body_capsule = CapsuleShape3D.new()
	body_shape.shape = body_capsule
	add_child(body_shape)
	head_shape = CollisionShape3D.new()
	head_sphere = SphereShape3D.new()
	head_shape.shape = head_sphere
	add_child(head_shape)
	apply_size(1.0)


func apply_size(value: float) -> void:
	size = value
	body_capsule.radius = BODY_RADIUS * value
	body_capsule.height = BODY_HEIGHT * value
	body_shape.position.y = BODY_HEIGHT * value / 2.0
	head_sphere.radius = HEAD_RADIUS * value
	head_shape.position.y = HEAD_Y * value


func fits_size(value: float) -> bool:
	var top := (HEAD_Y + HEAD_RADIUS) * value
	var probe := CapsuleShape3D.new()
	probe.radius = BODY_RADIUS * value
	probe.height = top - GROW_LIFT
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform = Transform3D(Basis(), global_position + Vector3(0, GROW_LIFT + probe.height / 2.0, 0))
	query.collision_mask = LAYER_WORLD | LAYER_ACTORS
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func update_growth(delta: float) -> void:
	var target: float = growth.target_size()
	if target > size and is_alive() and fits_size(target):
		apply_size(target)
	if visual:
		visual.scale = visual.scale.lerp(Vector3.ONE * size, minf(1.0, 6.0 * delta))


func speed_factor() -> float:
	return Growth.speed_factor(size)


func build_body_visual() -> void:
	visual = Node3D.new()
	add_child(visual)
	var body := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.38
	capsule.height = 1.45
	body.mesh = capsule
	body.position.y = 0.725
	body.material_override = _material(TEAM_COLORS[team])
	visual.add_child(body)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.21
	sphere.height = 0.42
	head.mesh = sphere
	head.position.y = 1.63
	head.material_override = _material(Color(0.86, 0.7, 0.58))
	visual.add_child(head)
	var visor := MeshInstance3D.new()
	var visor_mesh := BoxMesh.new()
	visor_mesh.size = Vector3(0.3, 0.08, 0.1)
	visor.mesh = visor_mesh
	visor.position = Vector3(0, 1.66, -0.18)
	visor.material_override = _material(Color(0.1, 0.1, 0.12))
	visual.add_child(visor)
	var gun := MeshInstance3D.new()
	var gun_mesh := BoxMesh.new()
	gun_mesh.size = Vector3(0.08, 0.1, 0.7)
	gun.mesh = gun_mesh
	gun.position = Vector3(0.22, 1.2, -0.4)
	gun.material_override = _material(Color(0.15, 0.15, 0.16))
	visual.add_child(gun)


func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	return m


func is_alive() -> bool:
	return not health.is_dead()


func can_act() -> bool:
	return is_alive() and not frozen


func eye_position() -> Vector3:
	return global_position + Vector3(0, EYE_HEIGHT * size, 0)


func chest_position() -> Vector3:
	return global_position + Vector3(0, CHEST_HEIGHT * size, 0)


func forward() -> Vector3:
	return -global_basis.z


func hit_zone(shape_index: int, hit_y: float) -> String:
	if shape_index == HEAD_SHAPE:
		return "head"
	if hit_y - global_position.y < LEGS_HEIGHT * size:
		return "legs"
	return "body"


func apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta


func die() -> void:
	down = true
	deaths += 1
	collision_layer = 0
	velocity = Vector3.ZERO
	if visual:
		visual.rotation.x = -PI / 2
		visual.position.y = 0.25


func respawn(pos: Vector3, yaw: float) -> void:
	global_position = pos
	rotation = Vector3(0, yaw, 0)
	velocity = Vector3.ZERO
	down = false
	health.reset()
	weapon.refill()
	collision_layer = LAYER_ACTORS
	frozen = true
	growth.reset()
	apply_size(1.0)
	if visual:
		visual.rotation = Vector3.ZERO
		visual.position = Vector3.ZERO
		visual.scale = Vector3.ONE
