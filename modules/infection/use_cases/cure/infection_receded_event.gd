class_name InfectionRecededEvent
extends GameEvent
## La infección retrocedió en un explorador.

var explorer_id: int
var level: int
var health_returned: int
var gift: CardType   # lo que había dado esa raíz


func _init(id: int, new_level: int, returned: int, given: CardType) -> void:
	explorer_id = id
	level = new_level
	health_returned = returned
	gift = given
