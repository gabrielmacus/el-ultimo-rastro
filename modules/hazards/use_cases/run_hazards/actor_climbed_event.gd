class_name ActorClimbedEvent
extends GameEvent
## El que estaba atrapado empieza a trepar, y va a quedar parado ahí.

var actor_id: int
var position: Vector2


func _init(id: int, place: Vector2) -> void:
	actor_id = id
	position = place
