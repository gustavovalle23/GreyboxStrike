extends RefCounted

const ARRIVE_DISTANCE := 0.9
const STUCK_TIME := 1.5
const SEARCH_TIME := 3.0

var waypoints
var lanes: Array = []
var enemy_base := 0
var rng := RandomNumberGenerator.new()
var reaction_time := 0.35
var aim_error := 0.03

var state := "advance"
var path: Array = []
var reaction_left := 0.0
var search_left := 0.0
var last_seen := Vector3.ZERO
var stuck_left := STUCK_TIME
var best_distance := INF
var engage_time := 0.0
var strafe := 0
var strafe_left := 0.0


func _init(graph, lane_nodes: Array, enemy_base_node: int, seed_value: int) -> void:
	waypoints = graph
	lanes = lane_nodes
	enemy_base = enemy_base_node
	rng.seed = seed_value
	reaction_time = rng.randf_range(0.35, 0.6)
	aim_error = rng.randf_range(0.035, 0.06)


func reset(pos: Vector3) -> void:
	state = "advance"
	reaction_left = 0.0
	_plan(pos, lanes[rng.randi_range(0, lanes.size() - 1)], enemy_base)


func think(dt: float, pos: Vector3, enemy_visible: bool, enemy_pos: Vector3) -> Dictionary:
	if enemy_visible:
		if state != "engage":
			state = "engage"
			reaction_left = reaction_time
			engage_time = 0.0
			strafe_left = 0.0
		last_seen = enemy_pos
		reaction_left -= dt
		engage_time += dt
		strafe_left -= dt
		if strafe_left <= 0.0:
			strafe = rng.randi_range(-1, 1)
			strafe_left = rng.randf_range(0.5, 1.2)
		return {"move": null, "aim": enemy_pos, "fire": reaction_left <= 0.0, "strafe": strafe, "error": current_error()}
	if state == "engage":
		state = "search"
		search_left = SEARCH_TIME
		path = [last_seen]
		_reset_progress()
	if state == "search":
		search_left -= dt
		if search_left <= 0.0:
			state = "advance"
			_plan(pos, lanes[rng.randi_range(0, lanes.size() - 1)], enemy_base)
	while not path.is_empty() and _flat_distance(pos, path[0]) < ARRIVE_DISTANCE:
		path.pop_front()
		_reset_progress()
	if path.is_empty():
		state = "advance"
		var roam: int = rng.randi_range(0, waypoints.nodes.size() - 1)
		_plan(pos, roam, roam)
	if path.is_empty():
		return {"move": null, "aim": pos + Vector3.FORWARD, "fire": false}
	_track_progress(dt, pos)
	if path.is_empty():
		return {"move": null, "aim": pos + Vector3.FORWARD, "fire": false}
	var target: Vector3 = path[0]
	return {"move": target, "aim": target + Vector3(0, 1.4, 0), "fire": false}


func current_error() -> float:
	return aim_error * maxf(0.35, 1.0 - engage_time * 0.4)


func _plan(pos: Vector3, via: int, goal: int) -> void:
	path = waypoints.path(pos, via, goal)
	_reset_progress()


func _reset_progress() -> void:
	stuck_left = STUCK_TIME
	best_distance = INF


func _track_progress(dt: float, pos: Vector3) -> void:
	var d := _flat_distance(pos, path[0])
	if d < best_distance - 0.2:
		best_distance = d
		stuck_left = STUCK_TIME
		return
	stuck_left -= dt
	if stuck_left <= 0.0:
		path.pop_front()
		_reset_progress()


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
