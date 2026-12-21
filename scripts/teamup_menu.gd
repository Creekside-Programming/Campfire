class_name TeamupMenu
extends Control

@onready var confirm_container: PanelContainer = $ConfirmContainer
@onready var request_sent_container: PanelContainer = $RequestSentContainer
@onready var request_container: PanelContainer = $RequestContainer

## Set in setup_confirm_container based on the passed player_id, passed to [signal confirmed].
## 0 when there is no active confirmation.
var confirmation_peer_id: int = 0

## Called when the user confirms a team with another player from the [member confirm_container].
## [param peer_id]: The peer ID of the player who we are sending the request to.
#signal confirmed(peer_id: int)


func _ready() -> void:
	confirm_container.visible = false
	request_sent_container.visible = false
	request_container.visible = false


func _process(delta: float) -> void:
	if confirm_container.visible:
		if Input.is_action_just_pressed("yes"):
			print_debug("Client {0} TeamupMenu: confirmed team with {1}. Adding teamup intent.".format([multiplayer.get_unique_id(), confirmation_peer_id]))
			TeamupManager.add_teamup_intent(confirmation_peer_id)
			confirm_container.visible = false
			confirmation_peer_id = 0
			request_sent_container.visible = true
			await get_tree().create_timer(5).timeout
			request_sent_container.visible = false
		
		if Input.is_action_just_pressed("no"):
			# do nothing
			confirm_container.visible = false
			confirmation_peer_id = 0


func setup_confirm_container(player_id: int):
	confirm_container.get_node("VBoxContainer/PlayerName").text = str(player_id)
	
	confirm_container.visible = true
	confirmation_peer_id = player_id


func setup_request_container(player_id: int):
	request_container.get_node("VBoxContainer/Sent").text = "{0} has sent you a team invite.".format([str(player_id)])
	
	request_container.visible = true
	confirmation_peer_id = player_id
	
