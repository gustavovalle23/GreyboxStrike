extends Node3D

const MAX_HOLES := 80
const TRACER_TIME := 0.06
const PUFF_TIME := 0.35

var holes: Array = []
var transient: Array = []
var hole_mesh: QuadMesh
var hole_material: StandardMaterial3D
var tracer_material: StandardMaterial3D
var dust_material: StandardMaterial3D
var blood_material: StandardMaterial3D


func _ready() -> void:
	hole_mesh = QuadMesh.new()
	hole_mesh.size = Vector2(0.07, 0.07)
	hole_material = _unshaded(Color(0.08, 0.08, 0.08))
	tracer_material = _unshaded(Color(1, 0.9, 0.6, 0.8))
	tracer_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_material = _unshaded(Color(0.75, 0.72, 0.66, 0.8))
	dust_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blood_material = _unshaded(Color(0.6, 0.05, 0.05, 0.9))
	blood_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA


func _unshaded(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func impact(pos: Vector3, normal: Vector3, flesh: bool) -> void:
	_puff(pos + normal * 0.05, blood_material if flesh else dust_material)
	if flesh:
		return
	var hole := MeshInstance3D.new()
	hole.mesh = hole_mesh
	hole.material_override = hole_material
	add_child(hole)
	hole.global_position = pos + normal * 0.01
	var up := Vector3.UP if absf(normal.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	hole.look_at(pos + normal, up)
	hole.rotate_object_local(Vector3.UP, PI)
	holes.append(hole)
	if holes.size() > MAX_HOLES:
		holes.pop_front().queue_free()


func tracer(from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 0.5:
		return
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.015, 0.015, length)
	mesh.mesh = box
	mesh.material_override = tracer_material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	mesh.global_position = (from + to) * 0.5
	mesh.look_at(to, Vector3.UP if absf((to - from).normalized().y) < 0.99 else Vector3.FORWARD)
	transient.append({"node": mesh, "left": TRACER_TIME})


func explosion(pos: Vector3, radius: float) -> void:
	_burst(pos, Color(1.0, 0.55, 0.15, 0.85), radius * 0.5, 0.35, Color(1.0, 0.6, 0.3), 8.0, radius * 2.0)
	_burst(pos + Vector3(0, 0.6, 0), Color(0.3, 0.3, 0.3, 0.6), radius * 0.6, 0.9, Color.BLACK, 0.0, 0.0)


func flash_burst(pos: Vector3) -> void:
	_burst(pos, Color(1, 1, 1, 0.95), 1.2, 0.25, Color(1, 1, 0.95), 16.0, 30.0)


func _burst(pos: Vector3, color: Color, end_radius: float, duration: float, light_color: Color, light_energy: float, light_range: float) -> void:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	mesh.mesh = sphere
	var m := _unshaded(color)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.material_override = m
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	mesh.global_position = pos
	mesh.scale = Vector3.ONE * 0.1
	transient.append({"node": mesh, "left": duration, "total": duration, "burst": end_radius, "material": m})
	if light_energy > 0.0:
		var light := OmniLight3D.new()
		light.light_color = light_color
		light.light_energy = light_energy
		light.omni_range = light_range
		add_child(light)
		light.global_position = pos + Vector3(0, 0.3, 0)
		transient.append({"node": light, "left": duration, "total": duration, "light": light_energy})


func _puff(pos: Vector3, material: StandardMaterial3D) -> void:
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.06
	sphere.height = 0.12
	mesh.mesh = sphere
	mesh.material_override = material
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	mesh.global_position = pos
	transient.append({"node": mesh, "left": PUFF_TIME, "grow": true})


func _process(delta: float) -> void:
	for i in range(transient.size() - 1, -1, -1):
		var t: Dictionary = transient[i]
		t.left -= delta
		if t.get("grow", false):
			t.node.scale = Vector3.ONE * (1.0 + (PUFF_TIME - t.left) * 6.0)
		elif t.has("burst"):
			var k: float = 1.0 - maxf(t.left, 0.0) / t.total
			t.node.scale = Vector3.ONE * maxf(0.1, t.burst * sqrt(k))
			t.material.albedo_color.a = (1.0 - k) * 0.9
		elif t.has("light"):
			t.node.light_energy = t.light * maxf(t.left, 0.0) / t.total
		if t.left <= 0.0:
			t.node.queue_free()
			transient.remove_at(i)


func clear() -> void:
	for h in holes:
		h.queue_free()
	holes.clear()
