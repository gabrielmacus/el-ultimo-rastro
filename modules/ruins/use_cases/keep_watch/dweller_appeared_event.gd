class_name DwellerAppearedEvent
extends GameEvent
## Alguien duerme adentro de una ruina.

var id: int
var type: AnimalType
var position: Vector2   # metros


func _init(actor_id: int, animal_type: AnimalType, at: Vector2) -> void:
	id = actor_id
	type = animal_type
	position = at
