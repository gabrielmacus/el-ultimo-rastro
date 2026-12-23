class_name GetMaximumHealthHandler
extends RefCounted
## Consulta: cuánta vida puede tener alguien.

var _health: HealthRepository


func _init(health: HealthRepository) -> void:
	_health = health


func handle(actor_id: int) -> int:
	return _health.maximum_of(actor_id)
