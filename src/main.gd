extends Node3D

const InputSetup = preload("res://src/core/input_setup.gd")
const RoundRules = preload("res://src/core/round_rules.gd")
const Lineup = preload("res://src/core/lineup.gd")
const MapBuilder = preload("res://src/world/map_builder.gd")
const Waypoints = preload("res://src/ai/waypoints.gd")
const Effects = preload("res://src/world/effects.gd")
const Hud = preload("res://src/ui/hud.gd")
const Menu = preload("res://src/ui/menu.gd")
const PlayerScript = preload("res://src/actors/player.gd")
const BotScript = preload("res://src/actors/bot.gd")
const PuppetScript = preload("res://src/actors/puppet.gd")
const Smoke = preload("res://src/core/smoke.gd")
const Session = preload("res://src/net/session.gd")
const Snapshot = preload("res://src/net/snapshot.gd")
const NetTest = preload("res://src/net/net_test.gd")
const Warehouse = preload("res://content/maps/warehouse.gd")
const Weapons = preload("res://content/weapons.gd")
const Economy = preload("res://src/core/economy.gd")
const Flash = preload("res://src/core/flash.gd")
const BotShop = preload("res://src/ai/bot_shop.gd")
const GrenadeScript = preload("res://src/world/grenade.gd")

const SIGHT_RANGE := 40.0
const SIGHT_FOV := 0.5
const CLOSE_RANGE := 4.0
const BOT_SEED := 11
const SEND_EVERY := 2
const SIM_LIMIT := 60 * 60 * 5
const HIT_NONE := 0
const HIT_WALL := 1
const HIT_FLESH := 2

var map: Dictionary = Warehouse.DATA
var rules = RoundRules.new()
var economy = Economy.new()
var grenades := {}
var next_grenade_id := 1
var waypoints
var effects
var hud
var menu
var menu_camera: Camera3D
var net
var net_test
var player
var actors: Array = []
var by_id := {}
var lineup: Array = []
var mode := "play"
var autostart := 0
var frame := 0
var stats := {"kills": 0, "shots": 0, "rounds": 0, "growths": 0, "max_size": 1.0, "buys": {}, "grenades": {"he": 0, "flash": 0}, "blinded": 0, "he_hits": 0}
var net_stats := {"snapshots": 0, "shot_fx": 0, "client_states": 0, "client_shots": 0, "kills": 0, "client_buys": 0, "client_throws": 0, "grenades_seen": 0}
var sim_frames := 0
var trace := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	InputSetup.ensure()
	MapBuilder.build(self, map)
	waypoints = Waypoints.new(map)
	effects = Effects.new()
	effects.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(effects)
	net = Session.new()
	net.name = "Net"
	net.main = self
	add_child(net)
	net.match_begun.connect(_begin_match)
	net.ended.connect(_on_net_ended)
	net.lobby_changed.connect(_on_lobby_changed)
	net.connected.connect(_on_connected)
	if "--smoke" in args:
		mode = "smoke"
		_speed_up(args, 20)
		_begin_offline()
	elif "--simulate" in args:
		mode = "simulate"
		trace = "--trace" in args
		_begin_offline()
	elif not Engine.has_meta("menu_message") and (_arg(args, "--host") != null or _arg(args, "--join") != null):
		_start_net_from_args(args)
	else:
		_show_menu(Engine.get_meta("menu_message", ""))


static func _arg(args: PackedStringArray, flag: String):
	for a in args:
		if a == flag:
			return ""
		if a.begins_with(flag + "="):
			return a.trim_prefix(flag + "=")
	return null


func _speed_up(args: PackedStringArray, fallback: int) -> void:
	var value = _arg(args, "--speed")
	var factor := fallback if value == null else maxi(1, int(value))
	if factor <= 1:
		return
	Engine.physics_ticks_per_second = 60 * factor
	Engine.max_physics_steps_per_frame = 4 * factor
	Engine.time_scale = factor


func _start_net_from_args(args: PackedStringArray) -> void:
	_speed_up(args, 1)
	var port_arg = _arg(args, "--port")
	var port: int = Session.DEFAULT_PORT if port_arg == null else int(port_arg)
	var name_arg = _arg(args, "--name")
	var player_name: String = "Jogador" if name_arg == null else name_arg
	if "--net-test" in args:
		net_test = NetTest.new()
		net_test.main = self
		add_child(net_test)
	else:
		_show_menu("")
		menu.name_edit.text = player_name
	var host_arg = _arg(args, "--host")
	if host_arg != null:
		var auto_arg = _arg(args, "--autostart")
		autostart = 0 if auto_arg == null else int(auto_arg)
		_host(player_name, port)
	else:
		var target := Menu.parse_address(_arg(args, "--join"), port)
		_join(player_name, target[0], target[1])


func _show_menu(message: String) -> void:
	Engine.remove_meta("menu_message")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu_camera = Camera3D.new()
	add_child(menu_camera)
	menu_camera.position = Vector3(0, 30, 30)
	menu_camera.look_at(Vector3.ZERO, Vector3.UP)
	menu_camera.current = true
	menu = Menu.new()
	menu.default_port = Session.DEFAULT_PORT
	add_child(menu)
	menu.show_status(message)
	menu.offline_chosen.connect(func():
		mode = "play"
		_begin_offline())
	menu.host_chosen.connect(_host)
	menu.join_chosen.connect(_join)
	menu.start_chosen.connect(func(): net.start_match())
	menu.back_chosen.connect(func(): _return_to_menu(""))


func _host(player_name: String, port: int) -> void:
	var err: String = net.host(port, player_name)
	if err != "":
		_fail_or_show(err)
		return
	mode = "host"
	if menu:
		var ips := Menu.local_addresses()
		var where := ", ".join(ips) if not ips.is_empty() else "seu IP"
		menu.show_lobby(true, "Partida aberta. Seus amigos entram com: %s (porta %d)." % [where, port])
		menu.set_players(net.players)


func _join(player_name: String, address: String, port: int) -> void:
	var err: String = net.join(address, port, player_name)
	if err != "":
		_fail_or_show(err)
		return
	mode = "client"
	if menu:
		menu.show_lobby(false, "Conectando a %s:%d…" % [address, port])


func _on_connected() -> void:
	if menu:
		menu.show_lobby(false, "Conectado. Aguardando o host iniciar a partida.")


func _on_lobby_changed(players: Array) -> void:
	if menu:
		menu.set_players(players)
	if net.is_host() and autostart > 0 and players.size() >= autostart + 1:
		net.start_match()


func _fail_or_show(message: String) -> void:
	if net_test:
		net_test.fail(message)
	elif menu:
		menu.show_status(message)


func _on_net_ended(reason: String) -> void:
	if net_test:
		net_test.connection_ended(reason)
		return
	_return_to_menu(reason)


func _return_to_menu(reason: String) -> void:
	net.close()
	Engine.set_meta("menu_message", reason)
	get_tree().reload_current_scene()


func is_host() -> bool:
	return mode == "host"


func is_client() -> bool:
	return mode == "client"


func _begin_offline() -> void:
	var humans := [] if mode == "simulate" else [{"peer": 1, "name": "Você"}]
	_begin_match(Lineup.build(humans))


func _begin_match(new_lineup: Array) -> void:
	if menu:
		menu.queue_free()
		menu = null
	if menu_camera:
		menu_camera.queue_free()
		menu_camera = null
	lineup = new_lineup
	_spawn_actors()
	if mode != "simulate":
		hud = Hud.new()
		add_child(hud)
		hud.buy_pressed.connect(buy)
	if not is_client():
		economy.reset(by_id.keys())
		_sync_money()
	if mode != "simulate" and mode != "smoke" and not net_test:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if mode == "smoke":
		var smoke := Smoke.new()
		smoke.main = self
		add_child(smoke)
	if not is_client():
		_start_round()


func _spawn_actors() -> void:
	var me := multiplayer.get_unique_id()
	var seed_value := BOT_SEED
	var sniper_picked := {}
	for e in lineup:
		var actor
		if e.peer != 0 and e.peer == me:
			actor = PlayerScript.new()
		elif e.peer == 0 and not is_client():
			actor = BotScript.new()
		else:
			actor = PuppetScript.new()
		actor.setup(e.id, e.team, e.label, self)
		actor.peer = e.peer
		add_child(actor)
		if actor.has_method("setup_brain"):
			actor.setup_brain(waypoints, map, seed_value)
			seed_value += 1
			actor.prefers_sniper = not sniper_picked.has(e.team)
			sniper_picked[e.team] = true
		elif actor.has_method("setup_puppet"):
			actor.setup_puppet(is_client(), e.peer != 0)
		else:
			player = actor
		actors.append(actor)
		by_id[e.id] = actor


func _respawn_all() -> void:
	effects.clear()
	_clear_grenades()
	var counters := {"blue": 0, "red": 0}
	for a in actors:
		var i: int = counters[a.team]
		counters[a.team] += 1
		var yaw := -PI / 2 if a.team == "blue" else PI / 2
		a.respawn(map.spawns[a.team][i], yaw)


func _roster() -> Dictionary:
	var roster := {}
	for a in actors:
		roster[a.actor_id] = a.team
	return roster


func _start_round() -> void:
	_respawn_all()
	rules.start_round(_roster())
	_bots_buy()
	_sync_money()
	_announce_round()
	_broadcast("start", [rules.round_number])
	for a in actors:
		_send_loadout(a)


func _bots_buy() -> void:
	for a in actors:
		if not a.has_method("shop_rolls"):
			continue
		var rolls: Array = a.shop_rolls()
		for item in BotShop.plan(economy.balance(a.actor_id), a.loadout.primary_id(), a.prefers_sniper, rolls[0], rolls[1]):
			_try_buy(a, item)


func _sync_money() -> void:
	if is_client():
		return
	for a in actors:
		a.money = economy.balance(a.actor_id)


func _send_loadout(a) -> void:
	if is_host() and a.peer > 1:
		var l = a.loadout
		net.loadout_event.rpc_id(a.peer, l.primary_id(), l.grenades.he, l.grenades.flash)


func _try_buy(actor, item: String) -> bool:
	if not rules.can_buy() or not actor.is_alive() or not Weapons.ALL.has(item):
		return false
	if not actor.loadout.can_take(item) or not economy.spend(actor.actor_id, economy.price(item)):
		return false
	actor.loadout.give(item)
	actor.money = economy.balance(actor.actor_id)
	stats.buys[item] = stats.buys.get(item, 0) + 1
	_send_loadout(actor)
	return true


func buy(item: String) -> void:
	if player == null:
		return
	if is_client():
		net.request_buy.rpc_id(1, item)
	else:
		_try_buy(player, item)


func buy_menu_open() -> bool:
	return hud != null and hud.is_buy_open()


func toggle_buy_menu() -> void:
	if hud == null:
		return
	var open: bool = not hud.is_buy_open() and rules.can_buy() and player.is_alive()
	hud.set_buy_open(open)
	if mode != "smoke" and not net_test:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED


func _announce_round() -> void:
	if hud:
		hud.message("Rodada %d" % rules.round_number, "", rules.freeze_time)


func _broadcast(event: String, data: Array) -> void:
	if is_host():
		net.phase_event.rpc(event, data)


func _physics_process(delta: float) -> void:
	if actors.is_empty():
		return
	frame += 1
	if buy_menu_open() and (not rules.can_buy() or not player.is_alive()):
		toggle_buy_menu()
	if is_client():
		if player and frame % SEND_EVERY == 0:
			net.client_state.rpc_id(1, rules.round_number, player.global_position, player.rotation.y)
		return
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
			_go_live()
			_broadcast("live", [])
		"next":
			_start_round()
		"match_over":
			var w: String = rules.match_winner()
			_show_match_over(w)
			_broadcast("match_over", [w])
		"restart":
			rules.reset_match()
			economy.reset(by_id.keys())
			for a in actors:
				a.kills = 0
				a.deaths = 0
				a.loadout.lose_all()
			_start_round()
	if is_host() and frame % SEND_EVERY == 0:
		net.snapshot.rpc(_pack_snapshot())


func _go_live() -> void:
	for a in actors:
		a.frozen = false
	if hud:
		hud.message("Vai!", "", 1.0)


func _show_round_winner(w: String) -> void:
	if hud:
		hud.message("%s venceu a rodada" % hud.TEAM_NAMES[w], w, rules.post_round_time)


func _show_match_over(w: String) -> void:
	if hud:
		hud.message("%s VENCE A PARTIDA" % hud.TEAM_NAMES[w], w, rules.match_over_time)


func _process(delta: float) -> void:
	if hud and player:
		hud.refresh(player, rules, actors, Input.is_action_pressed("scoreboard"), delta)


func _unhandled_input(event: InputEvent) -> void:
	if mode == "smoke" or mode == "simulate" or actors.is_empty() or net_test:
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
	if is_client():
		net.request_shot.rpc_id(1, from, dir, muzzle, shooter.weapon.id)
		_shot_effects(shooter, from, dir, muzzle)
		return
	var to: Vector3 = from + dir * shooter.weapon.max_range
	var hit := ray(from, to, shooter)
	var end: Vector3 = to
	var kind := HIT_NONE
	if hit:
		end = hit.position
		var target = hit.collider
		var flesh: bool = target.has_method("hit_zone")
		kind = HIT_FLESH if flesh else HIT_WALL
		effects.impact(hit.position, hit.normal, flesh)
		if flesh and target.team != shooter.team and target.is_alive():
			_damage(shooter, target, target.hit_zone(hit.shape, hit.position.y), shooter.weapon.damage, shooter.weapon.id)
	effects.tracer(muzzle, end)
	if is_host():
		net.shot_fx.rpc(shooter.actor_id, muzzle, end, hit.get("position", end), hit.get("normal", Vector3.UP), kind)


func _shot_effects(shooter, from: Vector3, dir: Vector3, muzzle: Vector3) -> void:
	var to: Vector3 = from + dir * shooter.weapon.max_range
	var hit := ray(from, to, shooter)
	if hit:
		effects.impact(hit.position, hit.normal, hit.collider.has_method("hit_zone"))
		to = hit.position
	effects.tracer(muzzle, to)


func _damage(shooter, target, zone: String, amount: float, weapon_id: String) -> void:
	var dealt: float = target.health.damage(amount, zone)
	if target == player and hud:
		hud.damaged(dealt)
	var killed: bool = target.health.is_dead()
	if shooter == player and hud:
		hud.hit_confirmed(killed)
	elif is_host() and shooter.peer > 1:
		net.hit_event.rpc_id(shooter.peer, killed)
	if not killed:
		return
	shooter.kills += 1
	stats.kills += 1
	economy.reward_for_kill(shooter.actor_id, weapon_id)
	shooter.money = economy.balance(shooter.actor_id)
	var level_before: int = shooter.growth.level()
	shooter.growth.add_kill()
	target.die()
	var grew: bool = shooter.growth.level() > level_before
	var new_size: float = shooter.growth.target_size() if grew else 0.0
	if grew:
		stats.growths += 1
	if hud:
		hud.kill(shooter, target, zone, weapon_id)
		if grew:
			hud.grew(shooter, new_size)
	if is_host():
		net.kill_event.rpc(shooter.actor_id, target.actor_id, zone, new_size, weapon_id)
	if rules.kill(target.actor_id) == "round_over":
		_round_over()


func _round_over() -> void:
	stats.rounds += 1
	economy.round_end(rules.winner, _roster())
	_sync_money()
	_show_round_winner(rules.winner)
	_broadcast("round_over", [rules.winner])
	if mode == "simulate":
		_finish_simulation()


func _pack_snapshot() -> Array:
	var list := []
	for a in actors:
		list.append(Snapshot.pack_actor(a.actor_id, a.global_position, a.rotation.y, a.health.hp, a.size, a.kills, a.deaths, a.money, a.held_weapon()))
	return [Snapshot.pack_rules(rules), list]


func net_client_state(peer: int, round_number: int, pos: Vector3, yaw: float) -> void:
	net_stats.client_states += 1
	if round_number != rules.round_number:
		return
	var a = by_id.get(Lineup.human_id(peer))
	if a and a.has_method("receive") and a.is_alive():
		a.receive(pos, yaw)


func net_request_shot(peer: int, from: Vector3, dir: Vector3, muzzle: Vector3, weapon_id: String) -> void:
	net_stats.client_shots += 1
	var a = by_id.get(Lineup.human_id(peer))
	if a == null or not a.can_act() or dir.length() < 0.5:
		return
	if weapon_id == a.loadout.primary_id():
		a.loadout.slot = "primary"
	elif weapon_id == a.loadout.secondary.id:
		a.loadout.slot = "secondary"
	else:
		return
	shoot(a, from, dir.normalized(), muzzle)


func net_request_buy(peer: int, item: String) -> void:
	net_stats.client_buys += 1
	var a = by_id.get(Lineup.human_id(peer))
	if a != null:
		_try_buy(a, item)


func net_request_throw(peer: int, kind: String, origin: Vector3, vel: Vector3) -> void:
	net_stats.client_throws += 1
	var a = by_id.get(Lineup.human_id(peer))
	if a == null or not a.can_act() or not kind in Weapons.GRENADES or a.loadout.grenades[kind] == 0:
		return
	a.loadout.grenades[kind] -= 1
	throw_grenade(a, kind, origin, vel)


func net_loadout(primary_id: String, he: int, flash: int) -> void:
	if player:
		player.loadout.apply(primary_id, he, flash)


func throw_grenade(thrower, kind: String, origin: Vector3, vel: Vector3) -> void:
	if is_client():
		net.request_throw.rpc_id(1, kind, origin, vel)
		return
	var id := next_grenade_id
	next_grenade_id += 1
	stats.grenades[kind] += 1
	_spawn_grenade(id, kind, thrower.actor_id, thrower.team, origin, vel, true)
	if is_host():
		net.grenade_event.rpc(id, kind, thrower.actor_id, thrower.team, origin, vel)


func _spawn_grenade(id: int, kind: String, thrower_id: String, team: String, origin: Vector3, vel: Vector3, live: bool) -> void:
	var g = GrenadeScript.new()
	g.setup(id, kind, thrower_id, team, Weapons.ALL[kind].fuse, live, self)
	add_child(g)
	g.launch(origin, vel)
	grenades[id] = g


func _clear_grenades() -> void:
	for id in grenades:
		if is_instance_valid(grenades[id]):
			grenades[id].queue_free()
	grenades.clear()


func detonate(g) -> void:
	var pos: Vector3 = g.global_position
	grenades.erase(g.grenade_id)
	g.queue_free()
	if is_host():
		net.detonate_event.rpc(g.grenade_id, g.kind, pos)
	var thrower = by_id.get(g.thrower_id)
	if g.kind == "he":
		effects.explosion(pos, Weapons.HE.radius)
		if thrower == null:
			return
		for a in actors.duplicate():
			if not a.is_alive() or a.team == g.thrower_team:
				continue
			var d: float = pos.distance_to(a.chest_position())
			if d < Weapons.HE.radius and _clear_line(pos, a.chest_position()):
				stats.he_hits += 1
				_damage(thrower, a, "body", Weapons.HE.damage * (1.0 - d / Weapons.HE.radius), "he")
	else:
		effects.flash_burst(pos)
		for a in actors:
			if a == player or not a.has_method("receive"):
				_flash(a, pos)


func _flash(a, pos: Vector3) -> void:
	if not a.is_alive():
		return
	var eye: Vector3 = a.eye_position()
	var t: float = Flash.blind_time(eye, a.look_direction(), pos, Weapons.FLASH.radius, Weapons.FLASH.blind_max, _clear_line(pos, eye))
	if t > 0.5:
		stats.blinded += 1
	a.blind(t)


func _clear_line(from: Vector3, to: Vector3) -> bool:
	var lift := from + Vector3(0, 0.15, 0)
	var query := PhysicsRayQueryParameters3D.create(lift, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func net_grenade(id: int, kind: String, thrower_id: String, team: String, origin: Vector3, vel: Vector3) -> void:
	net_stats.grenades_seen += 1
	if actors.is_empty():
		return
	_spawn_grenade(id, kind, thrower_id, team, origin, vel, false)


func net_detonate(id: int, kind: String, pos: Vector3) -> void:
	var g = grenades.get(id)
	grenades.erase(id)
	if g != null and is_instance_valid(g):
		g.queue_free()
	if kind == "he":
		effects.explosion(pos, Weapons.HE.radius)
	else:
		effects.flash_burst(pos)
		if player:
			_flash(player, pos)


func net_bye(peer: int) -> void:
	if net_test:
		net_test.client_left(peer)


func net_player_left(peer: int) -> void:
	var id := Lineup.human_id(peer)
	var old = by_id.get(id)
	if old == null:
		return
	var index := actors.find(old)
	var bot = BotScript.new()
	old.name = id + "_saiu"
	bot.setup(id, old.team, old.display_name, self)
	bot.peer = 0
	add_child(bot)
	bot.setup_brain(waypoints, map, BOT_SEED + 50 + index)
	bot.global_transform = old.global_transform
	bot.reset_physics_interpolation()
	bot.health.hp = old.health.hp
	bot.frozen = old.frozen
	bot.growth.round_kills = old.growth.round_kills
	bot.apply_size(old.size)
	bot.brain.reset(bot.global_position)
	if old.down:
		bot.die()
	bot.kills = old.kills
	bot.deaths = old.deaths
	bot.loadout = old.loadout
	bot.money = old.money
	old.queue_free()
	actors[index] = bot
	by_id[id] = bot
	var text := "%s saiu — um bot assumiu" % old.display_name
	if hud:
		hud.note(text)
	net.notice.rpc(text)


func net_snapshot(data: Array) -> void:
	if actors.is_empty() or Snapshot.round_of(data[0]) != rules.round_number:
		return
	net_stats.snapshots += 1
	Snapshot.unpack_rules(data[0], rules)
	for packed in data[1]:
		var s := Snapshot.unpack_actor(packed)
		var a = by_id.get(s.id)
		if a == null:
			continue
		a.money = s.money
		if a == player:
			if s.hp < a.health.hp and hud:
				hud.damaged(a.health.hp - s.hp)
		else:
			a.receive(s.pos, s.yaw)
			a.remote_weapon = s.weapon
		if not a.down:
			a.health.hp = s.hp
		if absf(a.size - s.size) > 0.001:
			a.apply_size(s.size)
		a.kills = s.kills
		a.deaths = s.deaths


func net_shot_fx(shooter_id: String, muzzle: Vector3, end: Vector3, hit_pos: Vector3, hit_normal: Vector3, hit_kind: int) -> void:
	net_stats.shot_fx += 1
	if player and shooter_id == player.actor_id:
		return
	if hit_kind != HIT_NONE:
		effects.impact(hit_pos, hit_normal, hit_kind == HIT_FLESH)
	effects.tracer(muzzle, end)


func net_kill(shooter_id: String, target_id: String, zone: String, grew_to: float, weapon_id: String) -> void:
	net_stats.kills += 1
	var shooter = by_id.get(shooter_id)
	var target = by_id.get(target_id)
	if shooter == null or target == null:
		return
	target.health.hp = 0.0
	if not target.down:
		target.die()
	rules.alive.erase(target_id)
	if hud:
		hud.kill(shooter, target, zone, weapon_id)
		if grew_to > 0.0:
			hud.grew(shooter, grew_to)


func net_hit(killed: bool) -> void:
	if hud:
		hud.hit_confirmed(killed)


func net_phase(event: String, data: Array) -> void:
	if actors.is_empty():
		return
	match event:
		"start":
			rules.round_number = data[0]
			rules.phase = "freeze"
			rules.phase_timer = rules.freeze_time
			rules.time_left = rules.round_time
			rules.alive = _roster()
			_respawn_all()
			_announce_round()
		"live":
			rules.phase = "live"
			_go_live()
		"round_over":
			rules.phase = "over"
			rules.winner = data[0]
			_show_round_winner(data[0])
		"match_over":
			_show_match_over(data[0])


func net_notice(text: String) -> void:
	if hud:
		hud.note(text)


func _trace() -> void:
	var line := "t=%ds" % (sim_frames / 60)
	for a in actors:
		if a.is_alive():
			line += " | %s %s (%.0f,%.0f) p%d" % [a.display_name, a.brain.state, a.global_position.x, a.global_position.z, a.brain.path.size()]
	print(line)


func _finish_simulation() -> void:
	print("simulação: rodada %d terminou, vencedor=%s, abates=%d, tiros=%d, crescimentos=%d, maior=%.2f×" % [rules.round_number, rules.winner, stats.kills, stats.shots, stats.growths, stats.max_size])
	print("           compras=%s granadas=%s cegos=%d atingidos por explosão=%d" % [str(stats.buys), str(stats.grenades), stats.blinded, stats.he_hits])
	if stats.rounds >= 2:
		print("simulação: ok")
		get_tree().quit(0)
