class_name CureHandler
extends RefCounted
## Usar un remedio: la infección baja un paso y devuelve la vida que se había llevado, y se va lo que dio la planta. Nunca se cura del todo.

var _infections: InfectionRepository


func _init(infections: InfectionRepository) -> void:
	_infections = infections


func handle(event: ItemUsedEvent) -> void:
	if not event.item.cures_infection or not _infections.can_recede(event.explorer_id):
		return
	var returned := _infections.cost_of(event.explorer_id)
	var gift := _infections.recede(event.explorer_id)
	EventBus.publish(InfectionRecededEvent.new(
		event.explorer_id, _infections.level_of(event.explorer_id), returned, gift))
