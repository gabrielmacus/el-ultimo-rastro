class_name RockStoppedEvent
extends GameEvent
## La piedra que rodaba llegó al final y se hizo pedazos.

var hazard_id: int
var position: Vector2


func _init(id: int, place: Vector2) -> void:
	hazard_id = id
	position = place
