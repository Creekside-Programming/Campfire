extends RigidBody3D

@export var log: PackedScene
@export_group("Nodes")
@export var area: Area3D
@export var lifetime: Timer
@export var log_spawnpoint: Marker3D

## The offset to spawn [member log] with.
const LOG_SPAWN_OFFSET := Vector3(0, 1, 0)

func _on_area_3d_area_entered(area: Area3D) -> void:
	if area.get_parent() is Player:
		var player: Player = area.get_parent()
		
		player.attack.connect(_do_chop)

func _on_area_3d_area_exited(area: Area3D) -> void:
	if area.get_parent() is Player:
		var player: Player = area.get_parent()
		
		player.attack.disconnect(_do_chop)

func _do_chop() -> void:
	chop.rpc()

@rpc("any_peer", "call_local", "reliable")
func chop() -> void:
	freeze = false
	# statistically applying a force is not necessary since rotations are randomized,
	# but just in case let's make sure it falls over
	# also yes this is desync but the tree has a 1sec lifecycle so it doesn't really
	# matter that much
	var force: Vector2 = Vector2(randf_range(-10,10), randf_range(-10,10))
	apply_force(Vector3(force.x,0,force.y),Vector3(0,5,0))
	
	lifetime.start()


func _on_lifetime_timeout() -> void:
	var logs = get_tree().get_first_node_in_group("logs")
	
	var log = log.instantiate()
	
	log.position = log_spawnpoint.global_position
	log.rotation = log_spawnpoint.global_rotation
	
	logs.add_child(log)
	
	queue_free()
