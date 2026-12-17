class_name Interactable
extends Node3D
## Base class for nodes which the player can interact with.
##
## [note]Please ensure that [method _ready] is run in the ready function of
## nodes that extend this class if ready is overwritten.[/note]

## For use in [method Player._physics_process] in calculating the length of an interaction ray
const INTERACTION_RAY_LENGTH := 2.5
## For [member CollisionObject3D.collision_mask] on [member interaction_area].
##
## Ensure this matches project settings.
const COLLISION_LAYER: int =  1 << 1 # layer 2

## The area which defines where this node can be interacted with.
@export var interaction_area: Area3D

func _ready() -> void:
	if not interaction_area:
		printerr("Interactable {0} must have an interaction_area defined.".format([name]))
		return
	
	interaction_area.collision_layer = COLLISION_LAYER
	
	print_debug("Interactable {0} is ready!".format([name]))

## Function to run when this node is interacted with.
func _interact(player: Player) -> void:
	pass
