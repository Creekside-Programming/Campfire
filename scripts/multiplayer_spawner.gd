extends MultiplayerSpawner

@export var player_scene: PackedScene

func _ready():
	if player_scene:
		add_spawnable_scene(player_scene.resource_path)
	
	NetworkManager.player_disconnected.connect(_on_player_disconnected)
	
	if multiplayer.is_server():
		# Spawn the host immediately
		_spawn_player(1)
		# Listen for clients joining mid-game
		NetworkManager.player_connected.connect(_on_player_connected)
	else:
		# If we are a client joining mid-game, notify the server we are ready
		_request_spawn.rpc_id(1, multiplayer.get_unique_id())

func _on_player_connected(peer_id, _player_info):
	if multiplayer.is_server():
		# For clients joining mid-game, wait for them to request a spawn 
		# once their game scene has finished loading.
		pass

@rpc("any_peer", "reliable")
func _request_spawn(peer_id: int):
	if not multiplayer.is_server():
		return
	# Ensure the sender ID matches the requested ID for security
	var sender_id = multiplayer.get_remote_sender_id()
	if sender_id == 0: 
		sender_id = 1
	_spawn_player(sender_id)

func _spawn_player(peer_id: int):
	var container = get_node(spawn_path)
	if not container:
		return
		
	if container.has_node(str(peer_id)):
		return
		
	var player = player_scene.instantiate()
	player.name = str(peer_id)
	container.add_child(player)

func _on_player_disconnected(peer_id):
	var container = get_node(spawn_path)
	if not container:
		return
		
	var node_name = str(peer_id)
	if container.has_node(node_name):
		container.get_node(node_name).queue_free()
