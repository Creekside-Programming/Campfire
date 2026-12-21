extends Node3D

@export var player_scene: PackedScene
@export var campfire_scene: PackedScene

var spawn_radius: float = 70.0
var spawn_start_angle_deg: float = 0.0
var spawn_face_outward: bool = false
var spawn_look_at_center: bool = false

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
		
		setup_players_and_campfires()
	
	TeamupManager.team_formed.connect(_team_formed)

func _on_player_disconnected(peer_id):
	var node_name = str(peer_id)
	if players_container.has_node(node_name):
		players_container.get_node(node_name).queue_free()


func setup_players_and_campfires() -> void:
	if not multiplayer.is_server():
		return
	
	# i like this better than using NetworkManager.players.size() for some reason
	var num_players := players_container.get_children().size()
	
	if num_players == 0:
		print("{0}: Cannot setup players and campfires when there are zero players.".format([name]))
		return
	
	if num_players == 1:
		var campfire: Campfire = campfire_scene.instantiate()
		# default transform works fine :thumbs_up:
		%Campfires.add_child(campfire, true)
		
		var player: Player = players_container.get_child(0)
		player.server_force_position(Vector3(
			campfire.position.x + 2,
			campfire.position.y,
			campfire.position.z
		))
		campfire.add_owner(int(player.name))
		
		print("{0}: Setup players and campfires in singleplayer arrangement.".format([name]))
		return

	var targets = players_container.get_children()
	var step := TAU / float(num_players)
	var start_rad := deg_to_rad(spawn_start_angle_deg)

	for i in num_players:
		var angle := start_rad + step * float(i)
		var player: Player = targets[i]
		var target_pos := Vector3(cos(angle) * spawn_radius, 0.0, sin(angle) * spawn_radius)
		
		# create campfire and place next to player
		var campfire: Campfire = campfire_scene.instantiate()
		campfire.position = target_pos
		%Campfires.add_child(campfire, true)
		campfire.add_owner(int(player.name))
		
		var yaw := NAN
		if spawn_look_at_center:
			var look_target := global_position + Vector3(0.0, target_pos.y, 0.0)
			yaw = _yaw_looking_at(target_pos, look_target)
		elif spawn_face_outward:
			# Godot's local forward is -Z; align -Z with the radial outward vector.
			var look_target := global_position + Vector3(cos(angle), target_pos.y, sin(angle))
			yaw = _yaw_looking_at(target_pos, look_target)
		
		var player_target_pos = Vector3(target_pos.x + 2, target_pos.y, target_pos.z)
		player.server_force_position(player_target_pos, yaw)
	
	print("{0}: Setup players and campfires in multiplayer arrangement ({1} players).".format([name, num_players]))

func _yaw_looking_at(from_pos: Vector3, to_pos: Vector3) -> float:
	var dir := to_pos - from_pos
	dir.y = 0.0
	if dir.length_squared() < 0.000001:
		return NAN
	# Matches Node3D.look_at(..., Vector3.UP), which points local -Z at to_pos.
	return atan2(-dir.x, -dir.z)


func get_player_from_id(id: int) -> Player:
	for player: Player in players_container:
		if player.get_id() == id:
			return player
	
	return null


func get_campfire_from_player(player: Player) -> Campfire:
	var player_id: int = player.get_id()
	for campfire: Campfire in %Campfires:
		if player_id in campfire.owners:
			return campfire
	
	return null

## [signal TeamupManager.team_formed]
func _team_formed(player_1_id: int, player_2_id: int):
	# TODO IMMEDIATELY: IF ONE PLAYER HAS A CAMPFIRE WITH MULTIPLE OWNERS MOVE THEM ALL
	var player_1_campfire = get_campfire_from_player(get_player_from_id(player_1_id))
	var player_2_campfire = get_campfire_from_player(get_player_from_id(player_2_id))
	
	# remove owners from both campfires: they will both be added to the new one later
	player_1_campfire.remove_owner(player_1_id)
	player_2_campfire.remove_owner(player_2_id)
	
	var new_campfire: Campfire = null
	if player_1_campfire.level > player_2_campfire:
		new_campfire = player_1_campfire
	elif player_2_campfire.level > player_1_campfire:
		new_campfire = player_2_campfire
	else:
		new_campfire = player_1_campfire
	
	new_campfire.add_owner(player_1_id)
	new_campfire.add_owner(player_2_id)
