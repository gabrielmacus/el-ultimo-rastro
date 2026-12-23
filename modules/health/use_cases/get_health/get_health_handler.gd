class_name GetHealthHandler
extends RefCounted
## Consulta: cuánta vida le queda a alguien. La usan también otros módulos.

var _health: HealthRepository


func _init(health: HealthRepository) -> void:
	_health = health


func handle(actor_id: int) -> int:
	return _health.health_of(actor_id)
