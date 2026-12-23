class_name ChangeMaximumHandler
extends RefCounted
## Cambia cuánta vida puede tener alguien, para siempre: ni durmiendo pasa de ahí.

var _health: HealthRepository


func _init(health: HealthRepository) -> void:
	_health = health


func handle(actor_id: int, amount: int) -> void:
	_health.change_maximum(actor_id, amount)
	EventBus.publish(HealthChangedEvent.new(actor_id, _health.health_of(actor_id)))
