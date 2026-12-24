class_name ActorFreedEvent
extends GameEvent
## Alguien que estaba atrapado salió.

var actor_id: int


func _init(id: int) -> void:
	actor_id = id
