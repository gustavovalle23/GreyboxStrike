extends RefCounted

const MapCheck = preload("res://src/world/map_check.gd")

var nodes: Array = []
var neighbors: Array = []
var boxes: Array = []


func _init(map: Dictionary) -> void:
	nodes = map.nodes.duplicate()
	boxes = map.boxes
	for i in nodes.size():
		neighbors.append([])
	for link in map.links:
		neighbors[link[0]].append(link[1])
		neighbors[link[1]].append(link[0])


func nearest(pos: Vector3) -> int:
	var best := -1
	var best_d := INF
	var fallback := 0
	var fallback_d := INF
	for i in nodes.size():
		var d := MapCheck.flat(pos).distance_to(MapCheck.flat(nodes[i]))
		if d < fallback_d:
			fallback_d = d
			fallback = i
		if d < best_d and not MapCheck.walk_blocked(pos, nodes[i], boxes, 0.2):
			best_d = d
			best = i
	return best if best >= 0 else fallback


func route(from: int, to: int) -> Array:
	if from == to:
		return [from]
	var came := {from: -1}
	var queue := [from]
	while not queue.is_empty():
		var current: int = queue.pop_front()
		if current == to:
			break
		for n in neighbors[current]:
			if not came.has(n):
				came[n] = current
				queue.append(n)
	if not came.has(to):
		return []
	var out := []
	var step := to
	while step != -1:
		out.push_front(step)
		step = came[step]
	return out


func path(pos: Vector3, via: int, goal: int) -> Array:
	var start := nearest(pos)
	var indices := route(start, via)
	var rest := route(via, goal)
	if rest.size() > 1:
		indices.append_array(rest.slice(1))
	var points := []
	for i in indices:
		points.append(nodes[i])
	return points
