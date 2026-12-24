class_name FloorCreakedEvent
extends GameEvent
## Alguien pisó algo flojo: cruje, y si se queda encima, cede.

var hazard: HazardData


func _init(creaking: HazardData) -> void:
	hazard = creaking
