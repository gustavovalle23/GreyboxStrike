extends "res://tests/case.gd"

const MapCheck = preload("res://src/world/map_check.gd")
const Warehouse = preload("res://content/maps/warehouse.gd")


func test_warehouse_is_valid() -> void:
	var errors: Array = MapCheck.validate(Warehouse.DATA)
	check(errors.is_empty(), "\n       ".join(errors))


func test_segment_against_rect() -> void:
	var rmin := Vector2(-1, -1)
	var rmax := Vector2(1, 1)
	check(MapCheck.segment_hits_rect(Vector2(-5, 0), Vector2(5, 0), rmin, rmax), "atravessa")
	check(not MapCheck.segment_hits_rect(Vector2(-5, 2), Vector2(5, 2), rmin, rmax), "passa por cima")
	check(not MapCheck.segment_hits_rect(Vector2(-5, 0), Vector2(-2, 0), rmin, rmax), "para antes")


func test_validation_catches_broken_maps() -> void:
	var broken: Dictionary = Warehouse.DATA.duplicate(true)
	broken.links.append([0, 4])
	broken.links.append([0, 99])
	broken.spawns.blue.append(Vector3(0, 0, 0))
	check_eq(MapCheck.validate(broken).size(), 3)
