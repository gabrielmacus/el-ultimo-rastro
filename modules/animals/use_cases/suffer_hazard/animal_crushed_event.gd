class_name AnimalCrushedEvent
extends GameEvent
## Un peligro del entorno acabó con uno de los que andan por el mapa.

var animal_id: int
var dropped: ResourceSourceType   # lo que deja; nulo si nada
var position: Vector2   # dónde queda eso
var hazard: HazardData


func _init(id: int, left: ResourceSourceType, place: Vector2, what: HazardData) -> void:
	animal_id = id
	dropped = left
	position = place
	hazard = what
