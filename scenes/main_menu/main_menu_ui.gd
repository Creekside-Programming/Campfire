extends Control

@onready var lobby_menu: Control = $LobbyMenu

func _on_start_game_pressed() -> void:
	NetworkManager.player_info.name = "Host"
	
	lobby_menu.visible = true
	
	var err = NetworkManager.create_game()
	#if err == OK:
		## Host starts and loads the game scene immediately
		#NetworkManager.load_game.rpc("res://scenes/game.tscn")
	#else:
		#print("Failed to host: ", err)


func _on_connect_game_pressed() -> void:
	NetworkManager.player_info.name = "Player2"
	
	lobby_menu.visible = true
	
	var err = NetworkManager.join_game("127.0.0.1")
	#if err == OK:
		#print("Connecting to server at: ", "127.0.0.1")
		## If the game is already running, the server will catch the connection
		## and automatically trigger load_game() for this client.
	#else:
		#print("Failed to join: ", err)
