@tool
class_name PlayerBox
extends Control

## Virtual property around [member name_label].text
@export var player_name: String:
	get:
		if name_label:
			return name_label.text
		else:
			return "name_label null"
	set(value):
		if name:
			name_label.text = value

## Path ([code]res://...[/code]) to a [Texture2D] resource to use for the [member image].
#@export var player_profile_picture_path: String:
	#get:
		#return player_profile_picture_path
	#set(value):
		#var img = Image.new()
		#img.load(value)
		#if img.is_empty():
			#image.texture = PlaceholderTexture2D.new()
		#else:
			#image.texture = ImageTexture.create_from_image(img)
		#player_profile_picture_path = value

@export_group("Nodes")
@export var image: TextureRect
@export var name_label: Label
