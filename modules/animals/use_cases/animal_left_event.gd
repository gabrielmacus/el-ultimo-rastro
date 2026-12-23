class_name AnimalLeftEvent
extends GameEvent
## Un animal ya no está en el mapa.

var animal_id: int


func _init(id: int) -> void:
	animal_id = id
