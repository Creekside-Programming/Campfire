class_name AdventurerModel
extends Node3D

@export var axe: Node3D

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var anim_tree: AnimationTree = $AnimationTree

var playback: AnimationNodeStateMachinePlayback
## used by [method update_movement_animation]
var blend_position: Vector2 = Vector2.ZERO

## Virtual property around [member axe].visible
var holding_axe: bool:
	set(value):
		axe.visible = value
	get():
		return axe.visible

func _ready() -> void:
	anim_tree.active = true
	playback = anim_tree.get("parameters/playback")
	#playback.start("Idle")


@rpc("authority", "call_local", "unreliable")
func update_movement_animation(direction: Vector2, delta: float) -> void:
	blend_position = blend_position.lerp(direction, delta * 8.0)
	anim_tree.set("parameters/BlendSpace2D/blend_position", blend_position)


@rpc("authority", "call_local", "reliable")
func attack() -> void:
	anim_tree.set("parameters/Attack/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


## note: this is unreliable because this is set every physics frame
@rpc("authority", "call_local", "unreliable")
func set_movement_speed_scale(speed_scale: float) -> void:
	anim_tree.set("parameters/MovementTimeScale/scale", speed_scale)
