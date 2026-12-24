class_name HealEveryoneHandler
extends RefCounted
## La noche cura a los animales lastimados, y al explorador si despierta después de caer. Cuánto depende de cómo se durmió.

var _health: HealthRepository


func _init(health: HealthRepository) -> void:
	_health = health


## Recibe qué porcentaje de la vida entera se recupera, y quiénes no.
func handle(percent: int, but: Array[int] = []) -> void:
	for actor_id in _health.actors():
		if actor_id not in but and _health.change(actor_id, _health.maximum_of(actor_id) * percent / 100):
			EventBus.publish(HealthChangedEvent.new(actor_id, _health.health_of(actor_id)))
