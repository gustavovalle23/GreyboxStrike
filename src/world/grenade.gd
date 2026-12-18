extends RigidBody3D

const LAYER_GRENADES := 4
const RADIUS := 0.09
const COLORS := {"he": Color(0.25, 0.4, 0.2), "flash": Color(0.85, 0.85, 0.9)}

var grenade_id := 0
var kind := ""
var thrower_id := ""
var thrower_team := ""
var fuse := 0.0
var live := false
var main: Node


func setup(id: int, grenade_kind: String, thrower: String, team: String, fuse_time: float, is_live: bool, game: Node) -> void:
	grenade_id = id
	kind = grenade_kind
	thrower_id = thrower
	thrower_team = team
	fuse = fuse_time
	live = is_live
	main = game
	name = "granada_%d" % id
	collision_layer = LAYER_GRENADES
	collision_mask = 1
	mass = 0.4
	continuous_cd = true
	var mat := PhysicsMaterial.new()
	mat.bounce = 0.35
	mat.friction = 0.7
	physics_material_override = mat
	linear_damp = 0.15
	angular_damp = 1.0
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	shape.shape = sphere
	add_child(shape)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.14, 0.17, 0.14)
	mesh.mesh = box
	var m := StandardMaterial3D.new()
	m.albedo_color = COLORS.get(kind, Color.WHITE)
	mesh.material_override = m
	add_child(mesh)


func launch(pos: Vector3, vel: Vector3) -> void:
	global_position = pos
	linear_velocity = vel
	angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if not live:
		return
	fuse -= delta
	if fuse <= 0.0:
		live = false
		main.detonate(self)
