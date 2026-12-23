class_name ActorHealedEvent
extends GameEvent
## Alguien se curó.

var actor_id: int
var amount: int


func _init(id: int, healed: int) -> void:
	actor_id = id
	amount = healed
