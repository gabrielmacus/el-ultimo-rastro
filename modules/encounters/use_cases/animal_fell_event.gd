class_name AnimalFellEvent
extends GameEvent
## Un animal perdió su última vida. La pelea puede seguir con otros.

var explorer_id: int
var animal_id: int
var type: AnimalType
var by: AnimalType   # quién lo tumbó, si no fue el explorador


func _init(id: int, fallen_id: int, animal_type: AnimalType, fallen_by: AnimalType = null) -> void:
	explorer_id = id
	animal_id = fallen_id
	type = animal_type
	by = fallen_by
