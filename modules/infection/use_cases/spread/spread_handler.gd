class_name SpreadHandler
extends RefCounted
## Aceptar en un lugar lo que da la planta hace crecer una raíz, igual que escucharla en una pelea.

var _infections: InfectionRepository


func _init(infections: InfectionRepository) -> void:
	_infections = infections


func handle(event: OptionChosenEvent) -> void:
	var gift := event.outcome.gift
	if gift == null or _infections.level_of(event.explorer_id) == InfectionRepository.MAXIMUM:
		return
	_infections.grow(event.explorer_id, gift)
	EventBus.publish(InfectionSpreadEvent.new(
		event.explorer_id, _infections.level_of(event.explorer_id), ListenHandler.HEALTH_COST, gift))
