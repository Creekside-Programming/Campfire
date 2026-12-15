extends Control

const GAME_SCENE = "res://scenes/game/game.tscn"

@export var player_box_1: PlayerBox
@export var player_box_2: PlayerBox
@export var player_box_3: PlayerBox
@export var player_box_4: PlayerBox

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	var player_boxes: Array[PlayerBox] = [
		player_box_1,
		player_box_2,
		player_box_3,
		player_box_4
	]
	
	var i = 0
	for peer_id in NetworkManager.players:
		if i > player_boxes.size() - 1:
			printerr("Too many players are connected for the lobby menu to display!")
			continue
		var player_info: NetworkManager.PlayerInfo = NetworkManager.players[peer_id]
		player_boxes[i].player_name = player_info.name
		i += 1


func _on_start_game_pressed() -> void:
	if not is_multiplayer_authority(): return
	
	NetworkManager.load_game.rpc(GAME_SCENE)
