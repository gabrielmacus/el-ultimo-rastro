class_name SpreadHandler
extends RefCounted
## La infección avanza un paso al aceptar en un lugar lo que da la planta, igual que al escucharla en una pelea, y con cada zona
## nueva. Nunca por el tiempo que pasa. Las caídas, en `TakeRootHandler`.

var _infections: InfectionRepository


func _init(infections: InfectionRepository) -> void:
	_infections = infections


func handle(event: OptionChosenEvent) -> void:
	var gift := event.outcome.gift
	if gift == null or _infections.level_of(event.explorer_id) == InfectionRepository.MAXIMUM:
		return
	_grow(event.explorer_id, gift)


## Más adentro de la selva, la planta está más cerca.
func on_zone_reached(_event: ZoneReachedEvent) -> void:
	for explorer_id in _infections.explorers():
		if _infections.level_of(explorer_id) < InfectionRepository.MAXIMUM:
			_grow(explorer_id, null)


func _grow(explorer_id: int, gift: CardType) -> void:
	_infections.grow(explorer_id, gift)
	EventBus.publish(InfectionSpreadEvent.new(
		explorer_id, _infections.level_of(explorer_id), _infections.cost_of(explorer_id), gift))
