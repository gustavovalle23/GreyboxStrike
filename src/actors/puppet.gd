extends "res://src/actors/combatant.gd"

const SMOOTH_RATE := 18.0

var smooth := false
var target_pos := Vector3.ZERO
var target_yaw := 0.0
var name_tag: Label3D


func setup_puppet(smoothing: bool, show_name: bool) -> void:
	smooth = smoothing
	build_body_visual()
	if show_name:
		name_tag = Label3D.new()
		name_tag.text = display_name
		name_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		name_tag.pixel_size = 0.009
		name_tag.font_size = 40
		name_tag.outline_size = 10
		name_tag.position.y = 2.15
		name_tag.modulate = TEAM_COLORS[team].lightened(0.4)
		visual.add_child(name_tag)


func receive(pos: Vector3, yaw: float) -> void:
	target_pos = pos
	target_yaw = yaw
	if not smooth:
		global_position = pos
		rotation.y = yaw


func _physics_process(delta: float) -> void:
	loadout.tick(delta)
	update_status(delta)
	if smooth:
		var k := minf(1.0, SMOOTH_RATE * delta)
		global_position = global_position.lerp(target_pos, k)
		rotation.y = lerp_angle(rotation.y, target_yaw, k)


func die() -> void:
	super.die()
	if name_tag:
		name_tag.visible = false


func respawn(pos: Vector3, yaw: float) -> void:
	super.respawn(pos, yaw)
	target_pos = pos
	target_yaw = yaw
	if name_tag:
		name_tag.visible = true
