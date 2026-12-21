class_name Player
extends CharacterBody3D
## Player node.
##
## Teamup system: 
## 1: Hey, do you want to team? (sends [method _interact])
## 2: Yeah, are you sure you want to do that? (sends [method confirm_teamup])
## 1: Yep, I want to team up with you! (presses Y on confirm container, emitting confirmed signal from [TeamupMenu])
## 2: Ok, me too! (presses Y on request container, emitting request_accepted signal from [TeamupMenu])
##
## [b]Note:[/b] Although [code]Player[/code] does not extend [Interactable], it serves as one
## only on clients that are not this node's authority. That means that for the current client,
## their player is [b]not[/b] interactable, but for all other players it [b]is[/b] interactable.
## We need the player to be interactable for the teamup feature. It isn't a "real" interactable
## because [Interactable] extends [Node3D] and this class extends [CharacterBody3D]

@export_group("Attributes")
@export_range(0, 1, 0.01) var heat: float = 0:
	get:
		return heat
	set(value):
		heat = clamp(value, 0, 1)
## The amount of heat that is substracted every frame if [member can_lost_heat] is [code]true[/code]
@export var heat_loss: float = 0.0001

@export_group("Speeds")
@export var speed: float = 5.0
@export var sprint_speed_multiplier: float = 1.5
@export var jump_velocity: float = 4.5
@export var look_speed: float = 0.002

@export_group("Nodes")
@export var area: Area3D
@export var neck: Node3D
@export var nametag: Label3D
@export var camera: Camera3D
@export var model: AdventurerModel
@export var axe_anim: AnimationPlayer
@onready var sub_viewport_camera: Camera3D = $CanvasLayer/SubViewportContainer/SubViewport/SubViewportCamera3D
## Nodes that are being carried will be added as children to this node and have their transform
## set to match this.
##
## Also see [member carrying].
@export var carry_marker: Marker3D
@export var hud: HUD

var mouse_captured: bool = false
var look_rotation: Vector2
## This can be set by things like campfires to make it so default substraction of [member heat] is stopped.
var can_lose_heat: bool = true
## Whatever node this player is currently carrying. Should usually be the child of [member carry_marker]
var carrying: Node3D = null

## Default [member camera] FOV.
const DEFAULT_FOV := 75.0
## [member camera] FOV when sprinting.
const SPRINTING_FOV := 85.0
## Default [member model] movement animation time scale.
const DEFAULT_MOVEMENT_TIME_SCALE := 1.35
## [member model] movement time scale when sprinting.
const SPRINTING_MOVEMENT_TIME_SCALE := 2.0

## Emitted when the player uses the attack key
signal attack

func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())

func _ready() -> void:
	look_rotation.y = rotation.y
	look_rotation.x = neck.rotation.x
	
	nametag.text = name
	
	if camera:
		camera.current = is_multiplayer_authority()
	else:
		printerr("Player camera is not defined. This is very bad.")
	
	if model:
		model.visible = !is_multiplayer_authority()
	else:
		printerr("Player model is not defined. This is very bad.")
	
	# will show the contents of other player's cameras if this is not set
	sub_viewport_camera.visible = is_multiplayer_authority()
	
	if is_multiplayer_authority():
		area.collision_layer = 0 # we don't want to accidentally interact with ourselves
	else:
		area.collision_layer = Interactable.COLLISION_LAYER

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority(): return
	
	# Mouse capturing
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		capture_mouse()
	if Input.is_key_pressed(KEY_ESCAPE):
		release_mouse()
	
	# Look around
	if mouse_captured and event is InputEventMouseMotion:
		rotate_look(event.relative)

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority(): return
	
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = jump_velocity

	# Get the input direction and handle the movement/deceleration.
	# As good practice, you should replace UI actions with custom gameplay actions.
	var input_dir := Input.get_vector("left", "right", "forward", "backward")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	var applied_speed = speed
	if Input.is_action_pressed("sprint"):
		applied_speed *= sprint_speed_multiplier
		set_fov(SPRINTING_FOV)
		model.set_movement_speed_scale.rpc(SPRINTING_MOVEMENT_TIME_SCALE)
	else:
		set_fov(DEFAULT_FOV)
		model.set_movement_speed_scale.rpc(DEFAULT_MOVEMENT_TIME_SCALE)
	
	if direction:
		velocity.x = direction.x * applied_speed
		velocity.z = direction.z * applied_speed
	else:
		velocity.x = move_toward(velocity.x, 0, applied_speed)
		velocity.z = move_toward(velocity.z, 0, applied_speed)
	model.update_movement_animation.rpc(input_dir, delta)

	move_and_slide()

	if Input.is_action_just_pressed("interact"):
		if carrying:
			request_drop()
		else:
			var success = _do_interact()
			if success:
				print_debug("{0}: interact successful".format([name]))
			else:
				print_debug("{0}: interact unsuccessful".format([name]))

## [Interactable] raycast.
##
## Adapted from: https://docs.godotengine.org/en/stable/tutorials/physics/ray-casting.html#d-ray-casting-from-screen
func _do_interact() -> bool:
	print("{0}: interact".format([name]))
	var mouse_position := get_viewport().get_mouse_position()
	var from := camera.project_ray_origin(mouse_position)
	var to := from + camera.project_ray_normal(mouse_position) * Interactable.INTERACTION_RAY_LENGTH
		
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = Interactable.COLLISION_LAYER
	query.collide_with_areas = true
	var result := get_world_3d().direct_space_state.intersect_ray(query)

	if result:
		var result_parent: Node = result.collider.get_parent()
		# instead of checking if nodeis Interactable do this instead since Player is not
		# an Interactable but still has an _interact for teamup
		# this is a shit solution but today is the due date .-.
		if result_parent.has_method("_interact"): # double check even though it really should be
			print_debug("{0}: running interact on {1}".format([name, result_parent.name]))
			result_parent._interact(self)
			return true
		else:
			print("Somehow, player {0} has managed to interact with an area on collision layer {1} that does not extend Interactable.".format([name, Interactable.COLLISION_LAYER]))
			return false

	return false


func _process(delta: float) -> void:
	if not is_multiplayer_authority(): return
	
	if can_lose_heat:
		heat -= 0.0001
		
	if Input.is_action_just_pressed("attack"):
		print("{0}: ATTACK!!!!".format([name]))
		model.attack.rpc()
		axe_anim.play("attack_held")
		attack.emit()

## Rotate us to look around.
## Base of controller rotates around y (left/right). Head rotates around x (up/down).
## Modifies look_rotation based on rot_input, then resets basis and rotates by look_rotation.
func rotate_look(rot_input: Vector2):
	look_rotation.x -= rot_input.y * look_speed
	look_rotation.x = clamp(look_rotation.x, deg_to_rad(-85), deg_to_rad(85))
	look_rotation.y -= rot_input.x * look_speed
	transform.basis = Basis()
	rotate_y(look_rotation.y)
	neck.transform.basis = Basis()
	neck.rotate_x(look_rotation.x)	
	
func capture_mouse():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	mouse_captured = true


func release_mouse():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	mouse_captured = false



## Requests that this player carry a given node.
func request_carry(node: Node3D) -> void:
	if not is_multiplayer_authority():
		return
	
	print_debug("Sending request for player {0} to carry node {1} to server...".format([name, node.name]))
	
	server_request_carry.rpc_id(1, node.get_path())

## Server receives a carry request.
@rpc("any_peer", "call_local", "reliable")
func server_request_carry(node_path: NodePath) -> void:
	if not multiplayer.is_server():
		return

	# Only accept requests from this player's authority.
	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return

	var node := get_tree().root.get_node_or_null(node_path) as Node3D
	if node == null:
		return
	
	print_debug("Accepted carry request from {0}: sending sync_carry for node {1} to all players.".format([multiplayer.get_remote_sender_id(), node_path]))

	sync_carry.rpc(node_path)

## Synchronizes carrying across all peers.
@rpc("any_peer", "call_local", "reliable")
func sync_carry(node_path: NodePath) -> void:
	if multiplayer.get_remote_sender_id() not in [0, 1]:
		return

	var node := get_tree().root.get_node_or_null(node_path) as Node3D
	if node == null:
		return

	# Drop the currently carried object.
	_drop_local()

	# Pick up the requested object.
	node.reparent(carry_marker)
	node.transform = Transform3D.IDENTITY

	if node is RigidBody3D:
		node.freeze = true

	carrying = node


## Requests that this player drop whatever they're carrying.
func request_drop() -> void:
	if not is_multiplayer_authority():
		return
		
	print_debug("Sending request for player {0} to drop to server...".format([name]))

	server_request_drop.rpc_id(1)


## Server receives a drop request.
@rpc("any_peer", "call_local", "reliable")
func server_request_drop() -> void:
	if not multiplayer.is_server():
		return

	if multiplayer.get_remote_sender_id() != get_multiplayer_authority():
		return
	
	print_debug("Accepted drop request from {0}: sending sync_drop to all players.".format([multiplayer.get_remote_sender_id()]))

	sync_drop.rpc()

## Synchronizes dropping across all peers.
@rpc("any_peer", "call_local", "reliable")
func sync_drop() -> void:
	if multiplayer.get_remote_sender_id() not in [0, 1]:
		return

	_drop_local()

## Performs the actual drop locally.
func _drop_local() -> void:
	for child in carry_marker.get_children():
		var entities := get_tree().get_first_node_in_group("entities")

		child.reparent(entities)

		if child is RigidBody3D:
			child.freeze = false

	carrying = null


## Server entry point: forces this player to a world position (and optional yaw).
func server_force_position(new_position: Vector3, yaw_radians: float = NAN, reset_velocity: bool = true) -> void:
	if not multiplayer.is_server():
		push_warning("server_force_position called on non-server peer.")
		return

	force_position.rpc(new_position, yaw_radians, reset_velocity)


## Applies a server-authoritative position change across all peers.
@rpc("any_peer", "call_local", "reliable")
func force_position(new_position: Vector3, yaw_radians: float = NAN, reset_velocity: bool = true) -> void:
	if multiplayer.get_remote_sender_id() not in [0, 1]:
		return

	global_position = new_position

	if not is_nan(yaw_radians):
		look_rotation.y = yaw_radians
		rotation.y = yaw_radians

	if reset_velocity:
		velocity = Vector3.ZERO
	
	print_debug("Completed force position change on player {0}".format([name]))

## Sets [member camera] FOV but with a tween.
func set_fov(fov: float) -> void:
	var tween = get_tree().create_tween()
	tween.tween_property(camera, "fov", fov, 0.1)


## Return the peer ID of this player.
func get_id() -> int:
	return int(name)

## Function to run when this node is interacted with.
##
## [param player]: the player that has interacted with us.
func _interact(player: Player) -> void:
	player.confirm_teamup.rpc_id(player.get_id(), self)

## [param player]: the player you are trying to team up with
@rpc("any_peer", "call_local", "reliable")
func confirm_teamup(player: Player) -> void:
	print("This is running on {0}: Player {1} has tried to team up with player {2}".format([str(multiplayer.get_unique_id()), name, player.name]))
	
	hud.teamup_menu.setup_confirm_container(player.get_id())
