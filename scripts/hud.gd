extends Control

@export var heat_label: Label
@export var can_lose_heat_label: Label

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	var local_player: Player = NetworkManager.get_local_player()
	if local_player == null:
		printerr("Tried to render HUD but could not get the local player from NetworkManager")
		return
	heat_label.text = "Heat: "+str(round(local_player.heat*100))+"%"
	can_lose_heat_label.text = "Can lose heat: "+str(local_player.can_lose_heat)
