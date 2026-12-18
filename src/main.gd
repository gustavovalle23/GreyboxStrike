extends Node3D

const InputSetup = preload("res://src/core/input_setup.gd")
const RoundRules = preload("res://src/core/round_rules.gd")
const MapBuilder = preload("res://src/world/map_builder.gd")
const Waypoints = preload("res://src/ai/waypoints.gd")
const Effects = preload("res://src/world/effects.gd")
const Hud = preload("res://src/ui/hud.gd")
const PlayerScript = preload("res://src/actors/player.gd")
const BotScript = preload("res://src/actors/bot.gd")
const Smoke = preload("res://src/core/smoke.gd")
const Warehouse = preload("res://content/maps/warehouse.gd")

const SIGHT_RANGE := 40.0
const SIGHT_FOV := 0.5
const CLOSE_RANGE := 4.0
const ROSTER := {
	"blue": ["Ana", "Bruno", "Carla", "Davi"],
	"red": ["Elias", "Fábio", "Gil", "Helena", "Íris"],
}

var map: Dictionary = Warehouse.DATA
var rules = RoundRules.new()
var waypoints
var effects
var hud
var player
var actors: Array = []
var mode := "play"
var stats := {"kills": 0, "shots": 0, "rounds": 0, "growths": 0, "max_size": 1.0}
var sim_frames := 0
var trace := false
const SIM_LIMIT := 60 * 60 * 5


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "--smoke" in args:
		mode = "smoke"
		_speed_up(args)
	elif "--simulate" in args:
		mode = "simulate"
		trace = "--trace" in args
	InputSetup.ensure()
	MapBuilder.build(self, map)
	waypoints = Waypoints.new(map)
	effects = Effects.new()
	add_child(effects)
	_spawn_actors()
	if mode != "simulate":
		hud = Hud.new()
		add_child(hud)
	if mode == "play":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if mode == "smoke":
		var smoke := Smoke.new()
		smoke.main = self
		add_child(smoke)
	_start_round()


func _speed_up(args: PackedStringArray) -> void:
	var factor := 20
	for a in args:
		if a.begins_with("--speed="):
			factor = maxi(1, int(a.trim_prefix("--speed=")))
	Engine.physics_ticks_per_second = 60 * factor
	Engine.max_physics_steps_per_frame = 4 * factor
	Engine.time_scale = factor


func _spawn_actors() -> void:
	var seed_value := 11
	for team in ["blue", "red"]:
		var names: Array = ROSTER[team].duplicate()
		if team == "blue":
			if mode == "simulate":
				names.append("Zeca")
			else:
				player = PlayerScript.new()
				player.setup("player", "blue", "Você", self)
				add_child(player)
				actors.append(player)
		for label in names:
			var bot := BotScript.new()
			bot.setup(label.to_lower(), team, label, self)
			add_child(bot)
			bot.setup_brain(waypoints, map, seed_value)
			seed_value += 1
			actors.append(bot)


func _start_round() -> void:
	effects.clear()
	var roster := {}
	var counters := {"blue": 0, "red": 0}
	for a in actors:
		var i: int = counters[a.team]
		counters[a.team] += 1
		var yaw := -PI / 2 if a.team == "blue" else PI / 2
		a.respawn(map.spawns[a.team][i], yaw)
		roster[a.actor_id] = a.team
	rules.start_round(roster)
	if hud:
		hud.message("Rodada %d" % rules.round_number, "", rules.freeze_time)


func _physics_process(delta: float) -> void:
	var event: String = rules.tick(delta)
	for a in actors:
		stats.max_size = maxf(stats.max_size, a.size)
	if mode == "simulate":
		if trace and sim_frames % 300 == 0:
			_trace()
		sim_frames += 1
		if sim_frames > SIM_LIMIT:
			print("simulação: FALHOU — nenhuma rodada terminou a tempo (abates=%d, tiros=%d)" % [stats.kills, stats.shots])
			get_tree().quit(1)
	match event:
		"round_over":
			_round_over()
		"live":
			for a in actors:
				a.frozen = false
			if hud:
				hud.message("Vai!", "", 1.0)
		"next":
			_start_round()
		"match_over":
			var w: String = rules.match_winner()
			if hud:
				hud.message("%s VENCE A PARTIDA" % hud.TEAM_NAMES[w], w, rules.match_over_time)
		"restart":
			rules.reset_match()
			for a in actors:
				a.kills = 0
				a.deaths = 0
			_start_round()


func _process(delta: float) -> void:
	if hud and player:
		hud.refresh(player, rules, actors, Input.is_action_pressed("scoreboard"), delta)


func _unhandled_input(event: InputEvent) -> void:
	if mode != "play":
		return
	if event.is_action_pressed("pause"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func ray(from: Vector3, to: Vector3, exclude: Node) -> Dictionary:
	var excluded: Array[RID] = [exclude.get_rid()]
	var query := PhysicsRayQueryParameters3D.create(from, to, 1 | 2, excluded)
	return get_world_3d().direct_space_state.intersect_ray(query)


func visible_enemy(viewer) -> Node:
	var best: Node = null
	var best_d := INF
	var eye: Vector3 = viewer.eye_position()
	var fwd: Vector3 = viewer.forward()
	for other in actors:
		if other.team == viewer.team or not other.is_alive():
			continue
		var to: Vector3 = other.chest_position() - eye
		var d := to.length()
		if d > SIGHT_RANGE or d >= best_d:
			continue
		if d > CLOSE_RANGE and fwd.dot(to / d) < SIGHT_FOV:
			continue
		var hit := ray(eye, other.chest_position(), viewer)
		if hit and hit.collider == other:
			best = other
			best_d = d
	return best


func shoot(shooter, from: Vector3, dir: Vector3, muzzle: Vector3) -> void:
	stats.shots += 1
	var to: Vector3 = from + dir * shooter.weapon.max_range
	var hit := ray(from, to, shooter)
	var end: Vector3 = to
	if hit:
		end = hit.position
		var target = hit.collider
		var flesh: bool = target.has_method("hit_zone")
		effects.impact(hit.position, hit.normal, flesh)
		if flesh and target.team != shooter.team and target.is_alive():
			_damage(shooter, target, target.hit_zone(hit.shape, hit.position.y))
	effects.tracer(muzzle, end)


func _damage(shooter, target, zone: String) -> void:
	var dealt: float = target.health.damage(shooter.weapon.damage, zone)
	if target == player and hud:
		hud.damaged(dealt)
	var killed: bool = target.health.is_dead()
	if shooter == player and hud:
		hud.hit_confirmed(killed)
	if not killed:
		return
	shooter.kills += 1
	stats.kills += 1
	var level_before: int = shooter.growth.level()
	shooter.growth.add_kill()
	target.die()
	var grew: bool = shooter.growth.level() > level_before
	if grew:
		stats.growths += 1
	if hud:
		hud.kill(shooter, target, zone)
		if grew:
			hud.grew(shooter)
	if rules.kill(target.actor_id) == "round_over":
		_round_over()


func _round_over() -> void:
	stats.rounds += 1
	if hud:
		var w: String = rules.winner
		hud.message("%s venceu a rodada" % hud.TEAM_NAMES[w], w, rules.post_round_time)
	if mode == "simulate":
		_finish_simulation()


func _trace() -> void:
	var line := "t=%ds" % (sim_frames / 60)
	for a in actors:
		if a.is_alive():
			line += " | %s %s (%.0f,%.0f) p%d" % [a.display_name, a.brain.state, a.global_position.x, a.global_position.z, a.brain.path.size()]
	print(line)


func _finish_simulation() -> void:
	print("simulação: rodada %d terminou, vencedor=%s, abates=%d, tiros=%d, crescimentos=%d, maior=%.2f×" % [rules.round_number, rules.winner, stats.kills, stats.shots, stats.growths, stats.max_size])
	if stats.rounds >= 2:
		print("simulação: ok")
		get_tree().quit(0)
