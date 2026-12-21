extends Node

var teamup_intents: Dictionary[int, int] = {}

signal team_formed(player_1_id: int, player_2_id: int)

## Requests to add a team-up intent.
## [param player_who_the_request_was_sent_to_id]: ID of the player to team up with.
func add_teamup_intent(player_who_the_request_was_sent_to_id: int) -> void:
	print_debug("TeamupManager: Sending team-up request from peer: ", multiplayer.get_unique_id())
	
	if multiplayer.is_server():
		_server_add_teamup_intent(multiplayer.get_unique_id(), player_who_the_request_was_sent_to_id)
	else:
		server_add_teamup_intent.rpc_id(1, player_who_the_request_was_sent_to_id)


## Adds a team-up intent on the server.
@rpc("any_peer", "call_remote", "reliable")
func server_add_teamup_intent(player_who_the_request_was_sent_to_id: int) -> void:
	print_debug("Received add_teamup_intent on peer {0} from remote sender {1}".format([multiplayer.get_unique_id(), multiplayer.get_remote_sender_id()]))
	
	if not multiplayer.is_server():
		return

	var player_id := multiplayer.get_remote_sender_id()

	_server_add_teamup_intent(player_id, player_who_the_request_was_sent_to_id)


## Server-side team-up intent handling.
func _server_add_teamup_intent(player_id: int, target_id: int) -> void:
	if player_id == target_id:
		print_debug("TeamupManager: _server_add_teamup_intent: player_id cannot be equal to target_id")
		return
	
	print("Server: Adding a teamup intent: player {0} wants to team with player {1}".format([player_id, target_id]))

	teamup_intents[player_id] = target_id

	_new_teamup_sent()


## Checks whether two players have requested to team up.
func _new_teamup_sent() -> void:
	for player_id: int in teamup_intents:
		var target_id: int = teamup_intents[player_id]

		# Check if the target has also requested to team up.
		if teamup_intents.get(target_id, -1) == player_id:
			teamup_intents.erase(player_id)
			teamup_intents.erase(target_id)

			team_formed.emit(player_id, target_id)
