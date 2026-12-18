extends Node

const TIME_LIMIT_MS := 15000
const MOVE_FRAMES := 40
const FIRE_FRAMES := 8
const MIN_SNAPSHOTS := 20
const MIN_CLIENT_STATES := 10
const MIN_PUPPET_TRAVEL := 1.5
const QUIT_DELAY_FRAMES := 20

var main: Node
var started_ms := 0
var live_frames := 0
var quit_in := -1
var puppet_start := Vector3.INF
var puppet_travel := 0.0
var finished := false
var threw := false


func _ready() -> void:
	started_ms = Time.get_ticks_msec()
	process_priority = -10


func _label() -> String:
	return "rede %s" % ("host" if main.is_host() else "cliente")


func _physics_process(_delta: float) -> void:
	if finished:
		return
	if quit_in >= 0:
		quit_in -= 1
		if quit_in == 0:
			_pass()
		return
	if Time.get_ticks_msec() - started_ms > TIME_LIMIT_MS:
		fail("tempo esgotado (%s)" % str(main.net_stats))
		return
	if main.is_client():
		_drive_client()
	elif main.is_host():
		_watch_host()


func _drive_client() -> void:
	var p = main.player
	if p == null or not p.can_act():
		return
	live_frames += 1
	if live_frames == 1:
		Input.action_press("move_forward")
	elif live_frames == MOVE_FRAMES:
		Input.action_release("move_forward")
		Input.action_press("fire")
	elif live_frames == MOVE_FRAMES + FIRE_FRAMES:
		Input.action_release("fire")
		main.buy("he")
	elif live_frames > MOVE_FRAMES + FIRE_FRAMES and not threw and p.loadout.grenades.he > 0:
		p.loadout.select("he")
		p._throw()
		threw = true
	var s: Dictionary = main.net_stats
	if threw and s.snapshots >= MIN_SNAPSHOTS and s.shot_fx > 0 and s.grenades_seen > 0 and p.money == 800 - 300:
		print("%s: snapshots=%d efeitos de tiro=%d granadas vistas=%d dinheiro=%d" % [_label(), s.snapshots, s.shot_fx, s.grenades_seen, p.money])
		main.net.bye.rpc_id(1)
		quit_in = QUIT_DELAY_FRAMES


func _watch_host() -> void:
	var puppet = _remote_human()
	if puppet == null or main.rules.phase != "live":
		return
	if puppet_start == Vector3.INF:
		puppet_start = puppet.global_position
	puppet_travel = maxf(puppet_travel, puppet.global_position.distance_to(puppet_start))


func _remote_human():
	for a in main.actors:
		if a.peer > 1:
			return a
	return null


func _host_ok() -> String:
	var s: Dictionary = main.net_stats
	if s.client_states < MIN_CLIENT_STATES:
		return "poucos estados do cliente (%d)" % s.client_states
	if puppet_travel < MIN_PUPPET_TRAVEL:
		return "o cliente não se moveu no host (%.2f m)" % puppet_travel
	if s.client_shots == 0:
		return "nenhum tiro do cliente chegou"
	if s.client_buys == 0:
		return "nenhuma compra do cliente chegou"
	if s.client_throws == 0:
		return "nenhuma granada do cliente chegou"
	return ""


func client_left(_peer: int) -> void:
	var problem := _host_ok()
	if problem != "":
		fail(problem)
		return
	print("%s: estados=%d tiros=%d compras=%d granadas=%d deslocamento=%.1f m" % [_label(), main.net_stats.client_states, main.net_stats.client_shots, main.net_stats.client_buys, main.net_stats.client_throws, puppet_travel])
	quit_in = QUIT_DELAY_FRAMES


func connection_ended(reason: String) -> void:
	if quit_in < 0:
		fail(reason)


func fail(message: String) -> void:
	if finished:
		return
	finished = true
	print("%s: FALHOU — %s" % [_label(), message])
	get_tree().quit(1)


func _pass() -> void:
	finished = true
	print("%s: ok" % _label())
	main.net.close()
	get_tree().quit(0)
