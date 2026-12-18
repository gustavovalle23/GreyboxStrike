extends "res://tests/case.gd"

const Waypoints = preload("res://src/ai/waypoints.gd")
const BotBrain = preload("res://src/ai/bot_brain.gd")
const Warehouse = preload("res://content/maps/warehouse.gd")

var map: Dictionary = Warehouse.DATA


func test_routes_follow_links() -> void:
	var w = Waypoints.new(map)
	check_eq(w.route(0, 4).size(), 5)
	check_eq(w.route(2, 2), [2])
	check_eq(w.nearest(Vector3(-25, 0, 1)), 0)


func test_nearest_ignores_nodes_behind_walls() -> void:
	var tiny := {
		"nodes": [Vector3(0, 0, -3), Vector3(0, 0, 8)],
		"links": [[0, 1]],
		"boxes": [{"at": Vector3(0, 0, -1.5), "size": Vector3(6, 3, 0.5), "kind": "wall"}],
	}
	var w = Waypoints.new(tiny)
	check_eq(w.nearest(Vector3.ZERO), 1, "o nó mais perto fica atrás da parede")


func test_bot_advances_through_a_lane_to_the_enemy_base() -> void:
	var w = Waypoints.new(map)
	var brain = BotBrain.new(w, map.lane_nodes, 4, 5)
	brain.reset(Vector3(-26, 0, 0))
	var path: Array = brain.path
	check(path.size() >= 3, "caminho com corredor")
	check_eq(path[path.size() - 1], map.nodes[4])


func test_bot_stops_and_fires_after_reacting() -> void:
	var w = Waypoints.new(map)
	var brain = BotBrain.new(w, map.lane_nodes, 4, 5)
	brain.reset(Vector3(-26, 0, 0))
	var enemy := Vector3(-10, 1.1, 0)
	var first: Dictionary = brain.think(0.1, Vector3(-26, 0, 0), true, enemy)
	check(first.move == null, "para de andar ao ver o inimigo")
	check(not first.fire, "tempo de reação")
	var later: Dictionary = brain.think(1.0, Vector3(-26, 0, 0), true, enemy)
	check(later.fire, "atira depois de reagir")


func test_aim_settles_while_tracking_a_target() -> void:
	var w = Waypoints.new(map)
	var brain = BotBrain.new(w, map.lane_nodes, 4, 5)
	brain.reset(Vector3(-26, 0, 0))
	var first: Dictionary = brain.think(0.1, Vector3(-26, 0, 0), true, Vector3(-10, 1.1, 0))
	var later: Dictionary = brain.think(2.0, Vector3(-26, 0, 0), true, Vector3(-10, 1.1, 0))
	check(later.error < first.error, "mira melhora com o tempo")
	check_near(later.error, brain.aim_error * 0.35, 0.0001, "limite mínimo")


func test_bot_searches_last_seen_position() -> void:
	var w = Waypoints.new(map)
	var brain = BotBrain.new(w, map.lane_nodes, 4, 5)
	brain.reset(Vector3(-26, 0, 0))
	brain.think(0.1, Vector3(-26, 0, 0), true, Vector3(-20, 1.1, 2))
	var d: Dictionary = brain.think(0.1, Vector3(-26, 0, 0), false, Vector3.ZERO)
	check_eq(brain.state, "search")
	check_eq(d.move, Vector3(-20, 1.1, 2))


func test_stuck_bot_skips_waypoint() -> void:
	var w = Waypoints.new(map)
	var brain = BotBrain.new(w, map.lane_nodes, 4, 5)
	brain.reset(Vector3(-26, 0, 0))
	var before: int = brain.path.size()
	for i in 40:
		brain.think(0.1, Vector3(-24, 0, 0), false, Vector3.ZERO)
	check(brain.path.size() < before, "pulou o ponto inalcançável")
