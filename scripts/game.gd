extends Node3D

@export var player_scene: PackedScene

@onready var players_container = $Players

func _enter_tree() -> void:
	# randomize the tree layout
	# yes this will lag game when you join but idgaf
	$ProtonScatter.global_seed = NetworkManager.game_seed

func _ready():
	NetworkManager.player_disconnected.connect(_on_player_disconnected)

	if multiplayer.is_server():
		for player_id in NetworkManager.players.keys():
			var scene: Player = player_scene.instantiate()
			scene.name = str(player_id) # this is converted back into an int in _enter_tree
			players_container.add_child(scene)

func _on_player_disconnected(peer_id):
	var node_name = str(peer_id)
	if players_container.has_node(node_name):
		players_container.get_node(node_name).queue_free()
