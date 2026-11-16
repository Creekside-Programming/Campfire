extends Node3D

const LARGE_AREA_HEAT_GIVE = 0.0002
const SMALL_AREA_HEAT_GIVE = 0.0008

@export_group("Nodes")
## The large area around the campfire that provides heat, but not at much as the [member small_area].
@export var large_area: Area3D
## A much smaller area around the campfire that provides a large amount of heat compared to the [member large_area].
@export var small_area: Area3D

## Players will be put in this list when they are in the [member large_area]
var players_in_large_area: Array[Player] = []
## Players will be put in this list when they are in the [member small_area]
var players_in_small_area: Array[Player] = []

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	for player in players_in_large_area:
		player.heat += LARGE_AREA_HEAT_GIVE
	for player in players_in_small_area:
		player.heat += SMALL_AREA_HEAT_GIVE


func _on_large_area_area_entered(area: Area3D) -> void:
	if area.get_parent().is_in_group("players"):
		var player: Player = area.get_parent()
		players_in_large_area.append(player)
		player.can_lose_heat = false
func _on_large_area_area_exited(area: Area3D) -> void:
	if area.get_parent().is_in_group("players"):
		var player: Player = area.get_parent()
		players_in_large_area.remove_at(players_in_large_area.find(player))
		player.can_lose_heat = true


func _on_small_area_area_entered(area: Area3D) -> void:
	if area.get_parent().is_in_group("players"):
		var player: Player = area.get_parent()
		players_in_small_area.append(player)
func _on_small_area_area_exited(area: Area3D) -> void:
	if area.get_parent().is_in_group("players"):
		var player: Player = area.get_parent()
		players_in_small_area.remove_at(players_in_small_area.find(player))
