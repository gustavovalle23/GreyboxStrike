extends SceneTree

const SOURCE_DIRS := ["res://src", "res://content"]
const UNIT_DIR := "res://tests/unit"


func _initialize() -> void:
	var failed := 0
	var total := 0
	for path in _scripts(SOURCE_DIRS):
		total += 1
		var source = load(path)
		if source == null or not source.can_instantiate():
			failed += 1
			print("FALHA  %s não compila" % path)
	for path in _scripts([UNIT_DIR]):
		var script: GDScript = load(path)
		if script == null or not script.can_instantiate():
			failed += 1
			print("FALHA  %s não compila" % path)
			continue
		for method in script.get_script_method_list():
			if not method.name.begins_with("test_"):
				continue
			total += 1
			var suite = script.new()
			suite.call(method.name)
			if not suite.failures.is_empty():
				failed += 1
				print("FALHA  %s :: %s" % [path.get_file(), method.name])
				for f in suite.failures:
					print("       %s" % f)
	print("%d verificações, %d falhas" % [total, failed])
	quit(1 if failed > 0 else 0)


func _scripts(dirs: Array) -> Array:
	var out := []
	for dir_path in dirs:
		var dir := DirAccess.open(dir_path)
		if dir == null:
			continue
		for file in dir.get_files():
			if file.ends_with(".gd"):
				out.append(dir_path + "/" + file)
		for sub in dir.get_directories():
			out.append_array(_scripts([dir_path + "/" + sub]))
	return out
