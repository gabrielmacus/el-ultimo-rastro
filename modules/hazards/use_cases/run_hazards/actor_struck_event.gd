class_name ActorStruckEvent
extends GameEvent
## A alguien le tocó un peligro del entorno.

var actor_id: int
var hazard: HazardData
var damage: int
var held_for: float   # segundos que queda atrapado


func _init(id: int, by: HazardData, hurt: int, seconds: float) -> void:
	actor_id = id
	hazard = by
	damage = hurt
	held_for = seconds
