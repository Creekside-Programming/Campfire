extends Control

@onready var lobby_menu: Control = $LobbyMenu

func _on_start_game_pressed() -> void:
	NetworkManager.player_info.name = "Host"
	
	lobby_menu.visible = true
	
	var err = NetworkManager.create_game()
	if err == OK:
		print("Successfully created game.")
	else:
		print("Failed to host: ", err)


func _on_connect_game_pressed() -> void:
	NetworkManager.player_info.name = "Client"
	
	lobby_menu.visible = true
	
	var err = NetworkManager.join_game("127.0.0.1")
	if err == OK:
		print("Connected to server at: ", "127.0.0.1")
	else:
		print("Failed to join: ", err)
