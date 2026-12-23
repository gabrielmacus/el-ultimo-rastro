class_name CureHandler
extends RefCounted
## Usar un remedio: una raíz retrocede y devuelve la vida que se había llevado. También se va lo que dio.

var _infections: InfectionRepository


func _init(infections: InfectionRepository) -> void:
	_infections = infections


func handle(event: ItemUsedEvent) -> void:
	if not event.item.cures_infection or _infections.level_of(event.explorer_id) == 0:
		return
	var gift := _infections.recede(event.explorer_id)
	EventBus.publish(InfectionRecededEvent.new(
		event.explorer_id, _infections.level_of(event.explorer_id), ListenHandler.HEALTH_COST, gift))
