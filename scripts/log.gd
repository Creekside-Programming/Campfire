class_name Log
extends Interactable

func _interact(player: Player) -> void:
	player.request_carry(self)
