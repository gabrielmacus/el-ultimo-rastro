class_name ActorFellEvent
extends GameEvent
## A alguien se le abrió el piso: está cayendo. Al llegar al fondo le toca (`ActorStruckEvent`).

var actor_id: int
var hazard: HazardData
var was_open: bool


func _init(id: int, into: HazardData, seen: bool) -> void:
	actor_id = id
	hazard = into
	was_open = seen
