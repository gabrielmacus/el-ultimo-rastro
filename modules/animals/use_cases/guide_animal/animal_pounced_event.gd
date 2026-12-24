class_name AnimalPouncedEvent
extends GameEvent
## El que acechaba escondido saltó.

var animal_id: int
var type: AnimalType
var position: Vector2


func _init(id: int, animal_type: AnimalType, place: Vector2) -> void:
	animal_id = id
	type = animal_type
	position = place
