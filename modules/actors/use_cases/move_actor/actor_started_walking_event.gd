class_name ActorStartedWalkingEvent
extends GameEvent
## Un actor estaba quieto y empezó a caminar.

var actor_id: int


func _init(id: int) -> void:
	actor_id = id
