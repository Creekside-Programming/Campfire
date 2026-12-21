
extends Node

signal player_connected(peer_id, player_info)
signal player_disconnected(peer_id)
signal server_disconnected

const PORT = 7000
const DEFAULT_SERVER_IP = "127.0.0.1"
const MAX_CONNECTIONS = 20

class PlayerInfo:
	var name: String = "Unnamed Player"
	
	func _to_string() -> String:
		return "PlayerInfo[name=%s]".format([name])
		
	func to_bytes() -> PackedByteArray:
		return var_to_bytes({
			"name": name
		})

	static func from_bytes(bytes: PackedByteArray) -> PlayerInfo:
		var data = bytes_to_var(bytes)

		var info = PlayerInfo.new()
		info.name = data.get("name", "Unnamed Player")

		return info

## Player info for every connected player, key is unique peer ID
var players: Dictionary[int, PlayerInfo] = {}
## Player info for THIS CLIENT
var player_info: PlayerInfo = PlayerInfo.new()

var game_in_progress = false
var current_game_scene_path = ""
## Seed used for procedural tree generation, determined by the host
var game_seed: int = 0

func _ready():
	multiplayer.peer_connected.connect(_on_player_connected)
	multiplayer.peer_disconnected.connect(_on_player_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_ok)
	multiplayer.connection_failed.connect(_on_connected_fail)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func join_game(address = "") -> Error:
	if address.is_empty():
		address = DEFAULT_SERVER_IP

	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, PORT)

	if error != OK:
		return error

	multiplayer.multiplayer_peer = peer

	var result: Error = await _wait_for_connection()

	if result != OK:
		multiplayer.multiplayer_peer = null

	return result


func _wait_for_connection() -> Error:
	var result: Array[Error] = []

	var on_connected := func() -> void:
		result.append(OK)

	var on_failed := func() -> void:
		result.append(ERR_CANT_CONNECT)

	multiplayer.connected_to_server.connect(on_connected, CONNECT_ONE_SHOT)
	multiplayer.connection_failed.connect(on_failed, CONNECT_ONE_SHOT)

	while result.is_empty():
		await get_tree().process_frame

	return result[0]

func create_game() -> Error:
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(PORT, MAX_CONNECTIONS)
	if error:
		return error
	multiplayer.multiplayer_peer = peer
	
	# synced by _sync_game_seed
	game_seed = randi_range(0, 10000)

	players[1] = player_info
	player_connected.emit(1, player_info)
	
	return OK

func remove_multiplayer_peer():
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	players.clear()
	game_in_progress = false
	current_game_scene_path = ""
	game_seed = 0 # probably not necessary but whatever

@rpc("authority", "call_local", "reliable")
func load_game(game_scene_path):
	game_in_progress = true
	current_game_scene_path = game_scene_path
	get_tree().change_scene_to_file(game_scene_path)

func _on_player_connected(id):
	for peer_id in players:
		_sync_player.rpc_id(id, peer_id, players[peer_id].to_bytes())
	
	# give our new client the seed
	if multiplayer.is_server():
		_sync_game_seed.rpc_id(id, game_seed)

## player_data is from PlayerInfo.to_bytes()
@rpc("any_peer", "reliable")
func _register_player(peer_id: int, player_data: PackedByteArray):
	if not multiplayer.is_server():
		return

	var sender_id = multiplayer.get_remote_sender_id()

	if sender_id != peer_id:
		return
		
	if players.has(peer_id):
		return
		
	var info = PlayerInfo.from_bytes(player_data)

	players[peer_id] = info
	player_connected.emit(peer_id, info)

	_sync_player.rpc(peer_id, player_data)

## player_data is from PlayerInfo.to_bytes()	
@rpc("authority", "call_remote", "reliable")
func _sync_player(peer_id: int, player_data: PackedByteArray):
	var info = PlayerInfo.from_bytes(player_data)

	players[peer_id] = info
	player_connected.emit(peer_id, info)

func _on_player_disconnected(id):
	players.erase(id)
	player_disconnected.emit(id)

func _on_connected_ok():
	var peer_id = multiplayer.get_unique_id()
	_register_player.rpc_id(1, peer_id, player_info.to_bytes())

func _on_connected_fail():
	remove_multiplayer_peer()

func _on_server_disconnected():
	remove_multiplayer_peer()
	server_disconnected.emit()


func get_local_player() -> Node:
	for player in get_tree().get_nodes_in_group("players"):
		if player.get_multiplayer_authority() == multiplayer.get_unique_id():
			return player

	return null

@rpc("authority", "call_local", "reliable")
func _sync_game_seed(seed: int):
	game_seed = seed
