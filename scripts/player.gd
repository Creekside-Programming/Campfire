class_name Player
extends CharacterBody3D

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

var mouse_captured: bool = false
var look_rotation: Vector2
## This can be set by things like campfires to make it so default substraction of [member heat] is stopped.
var can_lose_heat: bool = true
## Whatever node this player is currently carrying. Should usually be the child of [member carry_marker]
var carrying: Node3D = null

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
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)
	model.update_movement_animation.rpc(input_dir, delta)

	move_and_slide()
	
	# [Interactable] raycast
	# Adapted from: https://docs.godotengine.org/en/stable/tutorials/physics/ray-casting.html#d-ray-casting-from-screen
	if Input.is_action_just_pressed("interact"):
		print("{0}: interact".format([name]))
		var mouse_position := get_viewport().get_mouse_position()
		var from := camera.project_ray_origin(mouse_position)
		var to := from + camera.project_ray_normal(mouse_position) * Interactable.INTERACTION_RAY_LENGTH
		
		var query = PhysicsRayQueryParameters3D.create(from, to)
		query.collision_mask = Interactable.COLLISION_LAYER
		query.collide_with_areas = true
		var result := get_world_3d().direct_space_state.intersect_ray(query)

		if result:
			var result_parent = result.collider.get_parent()
			if result_parent is Interactable: # double check even though it really should be
				print_debug("{0}: running interact on {1}".format([name, result_parent.name]))
				result_parent._interact(self)
			else:
				print("Somehow, player {0} has managed to interact with an area on collision layer {1} that does not extend Interactable.".format([name, Interactable.COLLISION_LAYER]))
	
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

## Makes this player carry a given node
func carry(node: Node3D) -> void:
	# drop whatever we're carrying right now
	if carry_marker.get_child_count() > 0:
		## reparent whatever we're dropping to this
		var entities = get_tree().get_first_node_in_group("entities")
		
		for child in carry_marker.get_children(): # should only be one child but loop thru all just in case
			child.reparent(entities)
			
			if child is RigidBody3D:
				child.freeze = false
	
	# make the requested node a child of [member carry_marker]
	node.reparent(carry_marker)
	node.transform = Transform3D.IDENTITY # no transform so it is equal to the transform of [member carry_marker]
	
	if node is RigidBody3D:
		node.freeze = true
	
	carrying = node
