class_name ActorSentEvent
extends GameEvent
## Alguien pasó de golpe a otro lugar: cayó, entró o salió. No lo caminó.

var actor_id: int
var position: Vector2


func _init(id: int, place: Vector2) -> void:
	actor_id = id
	position = place
