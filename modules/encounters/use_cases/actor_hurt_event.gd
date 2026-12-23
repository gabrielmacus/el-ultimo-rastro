class_name ActorHurtEvent
extends GameEvent
## Alguien recibió daño, de un golpe o del veneno.

var actor_id: int
var amount: int
var is_poison: bool


func _init(id: int, damage: int, by_poison := false) -> void:
	actor_id = id
	amount = damage
	is_poison = by_poison
