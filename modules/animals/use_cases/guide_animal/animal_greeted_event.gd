class_name AnimalGreetedEvent
extends GameEvent
## Uno que confía en el explorador empezó a arrimarse a saludarlo.

var animal_id: int
var type: AnimalType


func _init(id: int, animal_type: AnimalType) -> void:
	animal_id = id
	type = animal_type
