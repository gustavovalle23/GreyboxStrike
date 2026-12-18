extends RefCounted

const KIND_COLORS := {
	"floor": Color(0.42, 0.43, 0.45),
	"wall": Color(0.62, 0.6, 0.56),
	"outer": Color(0.5, 0.52, 0.56),
	"crate": Color(0.66, 0.5, 0.3),
	"pillar": Color(0.55, 0.57, 0.62),
}

static var _textures := {}


static func build(root: Node3D, map: Dictionary) -> void:
	_environment(root)
	var half: Vector2 = map.half_extents
	var h: float = map.wall_height
	_box(root, Vector3(0, -0.5, 0), Vector3(half.x * 2, 1, half.y * 2), "floor")
	_box(root, Vector3(0, 0, -half.y - 0.5), Vector3(half.x * 2 + 2, h, 1), "outer")
	_box(root, Vector3(0, 0, half.y + 0.5), Vector3(half.x * 2 + 2, h, 1), "outer")
	_box(root, Vector3(-half.x - 0.5, 0, 0), Vector3(1, h, half.y * 2), "outer")
	_box(root, Vector3(half.x + 0.5, 0, 0), Vector3(1, h, half.y * 2), "outer")
	for box in map.boxes:
		_box(root, box.at, box.size, box.kind)
	for team in map.spawns:
		var p: Vector3 = map.spawns[team][0]
		var marker := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(5, 9)
		marker.mesh = plane
		marker.position = Vector3(p.x - signf(p.x), 0.01, p.z)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.25, 0.45, 0.85, 0.35) if team == "blue" else Color(0.85, 0.3, 0.25, 0.35)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		marker.material_override = m
		root.add_child(marker)


static func _environment(root: Node3D) -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.32, 0.5, 0.78)
	sky_mat.sky_horizon_color = Color(0.72, 0.78, 0.85)
	sky_mat.ground_horizon_color = Color(0.6, 0.6, 0.6)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_density = 0.004
	env.fog_light_color = Color(0.7, 0.75, 0.82)
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	root.add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	root.add_child(sun)


static func _box(root: Node3D, base: Vector3, size: Vector3, kind: String) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = base + Vector3(0, size.y * 0.5, 0)
	var shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = size
	shape.shape = box_shape
	body.add_child(shape)
	var mesh := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = size
	mesh.mesh = box_mesh
	mesh.material_override = _material(kind)
	body.add_child(mesh)
	root.add_child(body)


static func _material(kind: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = KIND_COLORS.get(kind, Color.GRAY)
	m.albedo_texture = _grid_texture(kind == "crate")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.5, 0.5, 0.5)
	m.roughness = 0.9
	return m


static func _grid_texture(dense: bool) -> ImageTexture:
	var key := "dense" if dense else "plain"
	if _textures.has(key):
		return _textures[key]
	var size := 128
	var img := Image.create(size, size, true, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1))
	var step := 32 if dense else 64
	for i in size:
		for j in size:
			var line := i % step < 2 or j % step < 2
			var fine := i % 16 == 0 or j % 16 == 0
			if line:
				img.set_pixel(i, j, Color(0.72, 0.72, 0.72))
			elif fine and not dense:
				img.set_pixel(i, j, Color(0.9, 0.9, 0.9))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_textures[key] = tex
	return tex
