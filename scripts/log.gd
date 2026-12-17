extends Interactable

func _interact(player: Player) -> void:
	player.carry(self)
