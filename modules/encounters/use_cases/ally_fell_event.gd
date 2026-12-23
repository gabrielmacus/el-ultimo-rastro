class_name AllyFellEvent
extends GameEvent
## Cayó el que peleaba al lado del explorador.

var explorer_id: int
var ally_id: int
var type: AnimalType


func _init(id: int, fallen_id: int, ally_type: AnimalType) -> void:
	explorer_id = id
	ally_id = fallen_id
	type = ally_type
