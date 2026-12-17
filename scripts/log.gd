extends Interactable

func _interact(player: Player) -> void:
	player.request_carry(self)
