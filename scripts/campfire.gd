class_name Campfire
extends Node3D

## Y-value of each level of campfire.
@export var position_levels: Array[float]
@export_group("Nodes")
@export var light_high: Light3D
## Campfire light with a lower [member Light3D.light_energy] than [member light_high].
@export var light_low: Light3D
@export var model: Node3D
@export var area: Area3D
@export var home_icon: Node3D

## Campfire level.
var level: int = 0
## Maximum level of the campfire. Calculated using [member position_levels] array size.
var max_size: int:
	get:
		return position_levels.size() - 1
## Array of peer IDs of the people who own this campfire.
##
## See [method add_owner] and [method remove_owner] for modifying this property.
var _owners: Array[int]

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	set_level(level) # make sure our transforms are all correct even for level 0
	
	area.collision_mask = Interactable.COLLISION_LAYER # make sure this is set to the one for interactables since the area on the log is also set to this
	
	update_home_icon_visibility()

## Inverts visibility of [member light_high] and [member light_low] to make a flickering effect.
func _on_light_flicker_timeout() -> void:
	light_high.visible = !light_high.visible
	light_low.visible = !light_low.visible

func set_level(p_level: int) -> void:
	if p_level > max_size:
		printerr("{0}: Campfire level {1} exceeds max level size of {2}".format([name, p_level, max_size]))
		return
	
	var scale_increment = p_level * 0.5
	
	model.scale = Vector3(3, 3, 3) + Vector3(scale_increment, scale_increment, scale_increment)
	
	var collision_shape: CollisionShape3D = area.get_child(0)
	(collision_shape.shape as SphereShape3D).radius = model.scale.x / 3
	
	model.position.y = position_levels[p_level]
	
	level = p_level


func _on_log_collision_area_area_entered(area: Area3D) -> void:
	if area.get_parent() is Log:
		var log: Log = area.get_parent()
		
		set_level(level + 1)
		
		log.queue_free()


func update_home_icon_visibility() -> void:
	if home_icon:
		home_icon.visible = multiplayer.get_unique_id() in _owners
	else:
		print("{0}: Cannot set home_icon visiblity when home_icon is null.".format([name]))


@rpc("authority", "call_local", "reliable")
func add_owner(peer_id: int) -> void:
	if peer_id not in _owners:
		_owners.append(peer_id)
	
	if is_node_ready():
		update_home_icon_visibility()


@rpc("authority", "call_local", "reliable")
func remove_owner(peer_id: int) -> void:
	_owners.erase(peer_id)
	
	if is_node_ready():
		update_home_icon_visibility()


@rpc("authority", "call_local", "reliable")
func sync_owners(owners: Array[int]) -> void:
	_owners = owners.duplicate()
	update_home_icon_visibility()


## shitty solution for fixing bug where non-host clients will not own their own campfires
func _on_sync_timer_timeout() -> void:
	if not multiplayer.is_server():
		return
	sync_owners.rpc(_owners)
