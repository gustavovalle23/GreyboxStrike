extends Node

signal lobby_changed(players: Array)
signal connected
signal ended(reason: String)
signal match_begun(lineup: Array)

const Lineup = preload("res://src/core/lineup.gd")

const DEFAULT_PORT := 24600
const NAME_LIMIT := 16

var main: Node
var role := "offline"
var players: Array = []
var my_name := ""
var in_match := false


func host(port: int, player_name: String) -> String:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(port, Lineup.MAX_HUMANS - 1) != OK:
		return "Não foi possível abrir a porta %d." % port
	multiplayer.multiplayer_peer = peer
	role = "host"
	my_name = clean_name(player_name)
	players = [{"peer": 1, "name": my_name}]
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	lobby_changed.emit(players)
	return ""


func join(address: String, port: int, player_name: String) -> String:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, port) != OK:
		return "Endereço inválido."
	multiplayer.multiplayer_peer = peer
	role = "client"
	my_name = clean_name(player_name)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	return ""


func close() -> void:
	if role == "offline":
		return
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	role = "offline"


static func clean_name(text: String) -> String:
	var n := text.strip_edges().substr(0, NAME_LIMIT)
	return n if n != "" else "Jogador"


func is_host() -> bool:
	return role == "host"


func is_client() -> bool:
	return role == "client"


func start_match() -> void:
	if not is_host() or in_match:
		return
	begin.rpc(Lineup.build(players))


func _on_peer_connected(peer: int) -> void:
	if in_match or players.size() >= Lineup.MAX_HUMANS:
		multiplayer.multiplayer_peer.disconnect_peer(peer)


func _on_peer_disconnected(peer: int) -> void:
	for i in players.size():
		if players[i].peer == peer:
			players.remove_at(i)
			break
	if in_match:
		main.net_player_left(peer)
	else:
		lobby.rpc(players)
		lobby_changed.emit(players)


func _on_connected() -> void:
	connected.emit()
	hello.rpc_id(1, my_name)


func _on_connection_failed() -> void:
	ended.emit("Não foi possível conectar ao host.")


func _on_server_disconnected() -> void:
	ended.emit("A conexão com o host foi encerrada.")


@rpc("any_peer", "reliable")
func hello(player_name: String) -> void:
	if not is_host() or in_match:
		return
	players.append({"peer": multiplayer.get_remote_sender_id(), "name": clean_name(player_name)})
	lobby.rpc(players)
	lobby_changed.emit(players)


@rpc("authority", "reliable")
func lobby(list: Array) -> void:
	players = list
	lobby_changed.emit(players)


@rpc("authority", "reliable", "call_local")
func begin(lineup: Array) -> void:
	in_match = true
	match_begun.emit(lineup)


@rpc("any_peer", "unreliable_ordered")
func client_state(round_number: int, pos: Vector3, yaw: float) -> void:
	if is_host():
		main.net_client_state(multiplayer.get_remote_sender_id(), round_number, pos, yaw)


@rpc("any_peer", "reliable")
func request_shot(from: Vector3, dir: Vector3, muzzle: Vector3, weapon_id: String) -> void:
	if is_host():
		main.net_request_shot(multiplayer.get_remote_sender_id(), from, dir, muzzle, weapon_id)


@rpc("any_peer", "reliable")
func request_buy(item: String) -> void:
	if is_host():
		main.net_request_buy(multiplayer.get_remote_sender_id(), item)


@rpc("any_peer", "reliable")
func request_throw(kind: String, origin: Vector3, vel: Vector3) -> void:
	if is_host():
		main.net_request_throw(multiplayer.get_remote_sender_id(), kind, origin, vel)


@rpc("any_peer", "reliable")
func bye() -> void:
	if is_host():
		main.net_bye(multiplayer.get_remote_sender_id())


@rpc("authority", "unreliable_ordered")
func snapshot(data: Array) -> void:
	main.net_snapshot(data)


@rpc("authority", "unreliable")
func shot_fx(shooter_id: String, muzzle: Vector3, end: Vector3, hit_pos: Vector3, hit_normal: Vector3, hit_kind: int) -> void:
	main.net_shot_fx(shooter_id, muzzle, end, hit_pos, hit_normal, hit_kind)


@rpc("authority", "reliable")
func kill_event(shooter_id: String, target_id: String, zone: String, grew_to: float, weapon_id: String) -> void:
	main.net_kill(shooter_id, target_id, zone, grew_to, weapon_id)


@rpc("authority", "reliable")
func loadout_event(primary_id: String, he: int, flash: int) -> void:
	main.net_loadout(primary_id, he, flash)


@rpc("authority", "reliable")
func grenade_event(grenade_id: int, kind: String, thrower_id: String, team: String, origin: Vector3, vel: Vector3) -> void:
	main.net_grenade(grenade_id, kind, thrower_id, team, origin, vel)


@rpc("authority", "reliable")
func detonate_event(grenade_id: int, kind: String, pos: Vector3) -> void:
	main.net_detonate(grenade_id, kind, pos)


@rpc("authority", "reliable")
func hit_event(killed: bool) -> void:
	main.net_hit(killed)


@rpc("authority", "reliable")
func phase_event(event: String, data: Array) -> void:
	main.net_phase(event, data)


@rpc("authority", "reliable")
func notice(text: String) -> void:
	main.net_notice(text)
