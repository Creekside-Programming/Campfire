extends Node3D

@export var player_scene: PackedScene

@onready var players_container = $Players

func _ready():
	NetworkManager.player_disconnected.connect(_on_player_disconnected)
	
	if multiplayer.is_server():
		# Host spawns themselves immediately
		_rpc_spawn_player(1)
	else:
		# Clients notify the server that their game scene is fully loaded and ready
		_notify_server_ready.rpc_id(1, multiplayer.get_unique_id())

@rpc("any_peer", "reliable")
func _notify_server_ready(peer_id):
	if not multiplayer.is_server():
		return
	
	# Validate sender ID for security
	var sender_id = multiplayer.get_remote_sender_id()
	if sender_id == 0:
		sender_id = peer_id
		
	# 1. Spawn all *existing* players for the newly joined client
	for existing_id in NetworkManager.players:
		_rpc_spawn_player.rpc_id(sender_id, existing_id)
		
	# 2. Spawn the new client for everyone else (including the host)
	_rpc_spawn_player.rpc(sender_id)

@rpc("call_local", "reliable")
func _rpc_spawn_player(peer_id):
	if players_container.has_node(str(peer_id)):
		return
		
	var player = player_scene.instantiate()
	player.name = str(peer_id)
	player.set_multiplayer_authority(peer_id)
	players_container.add_child(player)
	
	# Assign player name from NetworkManager data
	if player.has_node("Label"):
		player.get_node("Label").text = NetworkManager.players.get(peer_id, {}).get("name", "Player")

func _on_player_disconnected(peer_id):
	var node_name = str(peer_id)
	if players_container.has_node(node_name):
		players_container.get_node(node_name).queue_free()
