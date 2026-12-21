extends Control

@onready var lobby_menu: Control = $LobbyMenu
@onready var address_container: PanelContainer = $AddressContainer
@onready var address_enter: LineEdit = $AddressContainer/VBoxContainer/AddressEnter
@onready var error_label: Label = $ErrorLabel

const DEFAULT_ADDRESS := "127.0.0.1"

func _ready() -> void:
	address_container.visible = false
	error_label.visible = false
	
	address_enter.placeholder_text = DEFAULT_ADDRESS

func _on_start_game_pressed() -> void:
	NetworkManager.player_info.name = "Host"
	
	lobby_menu.visible = true
	
	var err := NetworkManager.create_game()
	if err == OK:
		print("Successfully hosted lobby.")
	else:
		_send_error("Failed to host: " + error_string(err))


func _on_connect_game_pressed() -> void:
	NetworkManager.player_info.name = "Client"
	
	address_container.visible = true

func setup_lobby(ip_addr: String):
	if ip_addr == null:
		ip_addr = DEFAULT_ADDRESS
	
	var err = await NetworkManager.join_game(ip_addr)
	if err == OK:
		print("Connected to server at: ", ip_addr)
		lobby_menu.visible = true
	else:
		_send_error("Failed to join: " + error_string(err))


func _on_address_connect_button_pressed() -> void:
	var ip = address_enter.text
	
	setup_lobby(ip)


func _send_error(err_text: String) -> void:
	error_label.text = err_text
	error_label.visible = true
	print("MainMenuUI: ", err_text)
	await get_tree().create_timer(5.0).timeout
	error_label.text = "NULL ERROR"
	error_label.visible = false
