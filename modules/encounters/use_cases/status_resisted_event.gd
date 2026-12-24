class_name StatusResistedEvent
extends GameEvent
## Una carta quiso asustar a alguien al que nada asusta.

var actor_id: int


func _init(id: int) -> void:
	actor_id = id
