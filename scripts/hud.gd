extends Control

@export var heat_label: Label
@export var can_lose_heat_label: Label

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	heat_label.text = "Heat: "+str(round(%Player.heat*100))+"%"
	can_lose_heat_label.text = "Can lose heat: "+str(%Player.can_lose_heat)
