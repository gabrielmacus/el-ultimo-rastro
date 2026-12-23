class_name ActorTurnedEvent
extends GameEvent
## Un actor pasó a mirar hacia otra de las ocho direcciones.

var actor_id: int
var facing: Vector2i


func _init(id: int, new_facing: Vector2i) -> void:
	actor_id = id
	facing = new_facing
