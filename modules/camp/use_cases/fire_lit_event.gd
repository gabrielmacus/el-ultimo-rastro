class_name FireLitEvent
extends GameEvent
## Se encendió la fogata del campamento.

var cost: Dictionary[ResourceType, int]


func _init(paid: Dictionary[ResourceType, int]) -> void:
	cost = paid
