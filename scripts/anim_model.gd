class_name AnimModel
extends Node3D

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var anim_tree: AnimationTree = $AnimationTree

var playback: AnimationNodeStateMachinePlayback
## used by [method update_movement_animation]
var blend_position: Vector2 = Vector2.ZERO

func _ready() -> void:
	anim_tree.active = true
	playback = anim_tree.get("parameters/playback")
	#playback.start("Idle")

@rpc("authority", "call_local", "reliable")
func play_animation(animation_name: String) -> void:
	if playback.get_current_node() != animation_name:
		playback.travel(animation_name)


@rpc("authority", "call_local", "unreliable")
func update_movement_animation(direction: Vector2, delta: float) -> void:
	blend_position = blend_position.lerp(direction, delta * 8.0)
	anim_tree.set("parameters/blend_position", blend_position)
