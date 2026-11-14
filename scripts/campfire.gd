extends Node3D

const LARGE_AREA_HEAT_GIVE = 0.0002
const SMALL_AREA_HEAT_GIVE = 0.0008

@export_group("Nodes")
## The large area around the campfire that provides heat, but not at much as the [member small_area].
@export var large_area: Area3D
## A much smaller area around the campfire that provides a large amount of heat compared to the [member large_area].
@export var small_area: Area3D

## This is set to [code]true[/code] when the player is in the [member large_area]
var in_large_area: bool = false
## This is set to [code]false[/code] when the player is in the [member small_area]
var in_small_area: bool = false

## Player
@onready var player: Player = %Player

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if in_large_area:
		player.heat += LARGE_AREA_HEAT_GIVE
	if in_small_area:
		player.heat += SMALL_AREA_HEAT_GIVE


func _on_large_area_area_entered(area: Area3D) -> void:
	if area == player.area:
		in_large_area = true
		player.can_lose_heat = false

func _on_large_area_area_exited(area: Area3D) -> void:
	if area == player.area:
		in_large_area = false
		player.can_lose_heat = true


func _on_small_area_area_entered(area: Area3D) -> void:
	if area == player.area:
		in_small_area = true
func _on_small_area_area_exited(area: Area3D) -> void:
	if area == player.area:
		in_small_area = false
