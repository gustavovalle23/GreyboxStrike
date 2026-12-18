extends RefCounted

const ACTOR_RADIUS := 0.45
const STEP_HEIGHT := 0.3


static func flat(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


static func segment_hits_rect(a: Vector2, b: Vector2, rmin: Vector2, rmax: Vector2) -> bool:
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	var p := [-d.x, d.x, -d.y, d.y]
	var q := [a.x - rmin.x, rmax.x - a.x, a.y - rmin.y, rmax.y - a.y]
	for i in 4:
		if absf(p[i]) < 0.000001:
			if q[i] < 0.0:
				return false
		else:
			var t: float = q[i] / p[i]
			if p[i] < 0.0:
				t0 = maxf(t0, t)
			else:
				t1 = minf(t1, t)
			if t0 > t1:
				return false
	return true


static func blocks_walking(box: Dictionary) -> bool:
	return box.at.y < 1.0 and box.size.y > STEP_HEIGHT


static func box_rect(box: Dictionary, margin: float) -> Array:
	var half := Vector2(box.size.x, box.size.z) * 0.5 + Vector2(margin, margin)
	var center := flat(box.at)
	return [center - half, center + half]


static func walk_blocked(a: Vector3, b: Vector3, boxes: Array, margin: float = ACTOR_RADIUS) -> bool:
	for box in boxes:
		if blocks_walking(box):
			var r := box_rect(box, margin)
			if segment_hits_rect(flat(a), flat(b), r[0], r[1]):
				return true
	return false


static func inside_box(p: Vector3, boxes: Array, margin: float = ACTOR_RADIUS) -> bool:
	for box in boxes:
		if blocks_walking(box):
			var r := box_rect(box, margin)
			var f := flat(p)
			if f.x > r[0].x and f.x < r[1].x and f.y > r[0].y and f.y < r[1].y:
				return true
	return false


static func inside_bounds(p: Vector3, half_extents: Vector2) -> bool:
	return absf(p.x) < half_extents.x - ACTOR_RADIUS and absf(p.z) < half_extents.y - ACTOR_RADIUS


static func validate(map: Dictionary) -> Array:
	var errors := []
	var nodes: Array = map.nodes
	var boxes: Array = map.boxes
	for i in nodes.size():
		if inside_box(nodes[i], boxes) or not inside_bounds(nodes[i], map.half_extents):
			errors.append("nó %d está dentro de um obstáculo ou fora do mapa" % i)
	for link in map.links:
		if link[0] < 0 or link[0] >= nodes.size() or link[1] < 0 or link[1] >= nodes.size():
			errors.append("ligação %s aponta para nó inexistente" % str(link))
		elif walk_blocked(nodes[link[0]], nodes[link[1]], boxes):
			errors.append("ligação %s atravessa um obstáculo" % str(link))
	for team in map.spawns:
		for p in map.spawns[team]:
			if inside_box(p, boxes) or not inside_bounds(p, map.half_extents):
				errors.append("spawn %s %s está bloqueado" % [team, str(p)])
	for team in map.base_nodes:
		if map.base_nodes[team] >= nodes.size():
			errors.append("base de %s aponta para nó inexistente" % team)
	for n in map.lane_nodes:
		if n >= nodes.size():
			errors.append("corredor %d aponta para nó inexistente" % n)
	return errors
