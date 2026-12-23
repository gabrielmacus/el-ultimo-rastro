class_name ChangeHealthHandler
extends RefCounted
## Lastimar (cantidad negativa) o curar a alguien.

var _health: HealthRepository


func _init(health: HealthRepository) -> void:
	_health = health


func handle(actor_id: int, amount: int) -> void:
	if _health.change(actor_id, amount):
		EventBus.publish(HealthChangedEvent.new(actor_id, _health.health_of(actor_id)))
