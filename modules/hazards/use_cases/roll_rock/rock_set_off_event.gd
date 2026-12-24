class_name RockSetOffEvent
extends GameEvent
## Algo soltó una piedra: el piso tiembla y ya se sabe por dónde viene.

var hazard: HazardData


func _init(rock: HazardData) -> void:
	hazard = rock
