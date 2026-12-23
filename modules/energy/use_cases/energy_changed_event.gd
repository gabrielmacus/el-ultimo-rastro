class_name EnergyChangedEvent
extends GameEvent
## La energía de un explorador subió o bajó.

var explorer_id: int
var current: int


func _init(id: int, new_current: int) -> void:
	explorer_id = id
	current = new_current
