class_name AnimalLurkedEvent
extends GameEvent
## Uno vio a otro y se metió en el pasto a acecharlo.

var animal_id: int
var position: Vector2


func _init(id: int, place: Vector2) -> void:
	animal_id = id
	position = place
