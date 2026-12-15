class_name AnimModel
extends Node3D

@onready var anim: AnimationPlayer = $AnimationPlayer
@onready var anim_tree: AnimationTree = $AnimationTree

var playback: AnimationNodeStateMachinePlayback

func _ready() -> void:
	anim_tree.active = true
	playback = anim_tree.get("parameters/playback")
	playback.start("Idle")

@rpc("authority", "call_local", "reliable")
func play_animation(animation_name: String) -> void:
	if playback.get_current_node() != animation_name:
		playback.travel(animation_name)
