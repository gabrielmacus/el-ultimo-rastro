class_name AnimalWokeEvent
extends GameEvent
## Uno que dormía oyó al explorador y se levanta.

var animal_id: int
var type: AnimalType
var position: Vector2   # metros


func _init(id: int, animal_type: AnimalType, at: Vector2) -> void:
	animal_id = id
	type = animal_type
	position = at
