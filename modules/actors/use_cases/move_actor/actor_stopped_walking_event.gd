class_name ActorStoppedWalkingEvent
extends GameEvent
## Un actor caminaba y se detuvo.

var actor_id: int


func _init(id: int) -> void:
	actor_id = id
