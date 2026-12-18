extends Node

const STEP_LIMIT := 3600
const SCRIPT := [
	{"wait": 20},
	{"shot": "01_spawn"},
	{"until": "live"},
	{"hold": ["move_forward"], "frames": 70},
	{"shot": "02_moving"},
	{"check": "moved"},
	{"look": Vector2(-0.35, 0.0), "frames": 20},
	{"hold": ["move_forward", "walk"], "frames": 40},
	{"hold": ["fire"], "frames": 12},
	{"shot": "03_firing"},
	{"wait": 20},
	{"press": "reload", "frames": 10},
	{"shot": "04_reloading"},
	{"wait": 160},
	{"check": "reloaded"},
	{"until": "kill"},
	{"wait": 2},
	{"shot": "05_first_kill"},
	{"hold": ["scoreboard"], "frames": 4, "shot": "06_scoreboard"},
	{"until": "round_over"},
	{"wait": 30},
	{"shot": "07_round_over"},
	{"until": "next_round"},
	{"wait": 20},
	{"shot": "08_next_round"},
	{"done": true},
]

var main: Node
var step := 0
var frames := 0
var busy := false
var held: Array = []
var errors: Array = []
var start_pos := Vector3.ZERO
var start_round := 0
var out_dir := ""


func _ready() -> void:
	out_dir = ProjectSettings.globalize_path("res://smoke/")
	DirAccess.make_dir_recursive_absolute(out_dir)
	process_priority = -10


func _physics_process(_delta: float) -> void:
	if busy or step >= SCRIPT.size():
		return
	var entry: Dictionary = SCRIPT[step]
	frames += 1
	if frames > STEP_LIMIT:
		errors.append("passo %d (%s) passou do limite" % [step, str(entry)])
		_advance()
		return
	if frames == 1:
		start_round = main.rules.round_number
		if start_pos == Vector3.ZERO:
			start_pos = main.player.global_position
	if entry.has("wait"):
		if frames >= entry.wait:
			_advance()
	elif entry.has("until"):
		if _reached(entry.until):
			_advance()
	elif entry.has("hold"):
		_hold(entry.hold)
		if frames >= entry.frames:
			if entry.has("shot"):
				_capture(entry.shot, true)
			else:
				_release()
				_advance()
	elif entry.has("shot"):
		_capture(entry.shot, false)
	elif entry.has("press"):
		if frames == 1:
			_hold([entry.press])
		elif frames == 2:
			_release()
		if frames >= entry.frames:
			_advance()
	elif entry.has("look"):
		var per: Vector2 = entry.look / float(entry.frames)
		main.player.look(per.x, per.y)
		if frames >= entry.frames:
			_advance()
	elif entry.has("check"):
		_check(entry.check)
		_advance()
	elif entry.has("done"):
		_finish()


func _reached(what: String) -> bool:
	match what:
		"live":
			return main.rules.phase == "live"
		"kill":
			return main.stats.kills > 0
		"round_over":
			return main.rules.phase != "live" and main.rules.phase != "freeze"
		"next_round":
			return main.rules.round_number > start_round
	return false


func _check(what: String) -> void:
	match what:
		"moved":
			if main.player.global_position.distance_to(start_pos) < 2.0:
				errors.append("o jogador não se moveu")
		"reloaded":
			var w = main.player.weapon
			if main.player.is_alive() and w.ammo != w.magazine_size:
				errors.append("a recarga não encheu o pente (%d)" % w.ammo)


func _hold(actions: Array) -> void:
	for a in actions:
		if not a in held:
			Input.action_press(a)
			held.append(a)


func _release() -> void:
	for a in held:
		Input.action_release(a)
	held.clear()


func _advance() -> void:
	step += 1
	frames = 0


func _capture(shot_name: String, release_after: bool) -> void:
	busy = true
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir + shot_name + ".png")
	print("smoke: %s" % shot_name)
	if release_after:
		_release()
	busy = false
	_advance()


func _finish() -> void:
	step = SCRIPT.size()
	if main.stats.shots == 0:
		errors.append("ninguém atirou")
	for e in errors:
		print("smoke: ERRO %s" % e)
	print("smoke: abates=%d tiros=%d rodadas=%d placar=%s" % [main.stats.kills, main.stats.shots, main.rules.round_number, str(main.rules.score)])
	print("smoke: ok" if errors.is_empty() else "smoke: falhou")
	get_tree().quit(0 if errors.is_empty() else 1)
