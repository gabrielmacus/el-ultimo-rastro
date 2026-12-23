class_name HealthChangedEvent
extends GameEvent
## La vida de alguien subió o bajó.

var actor_id: int
var current: int


func _init(id: int, new_current: int) -> void:
	actor_id = id
	current = new_current
