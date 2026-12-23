class_name ListenHandler
extends RefCounted
## Dejar que la infección avance a cambio de una carta de la planta. Dormir no devuelve lo que cuesta.

const HEALTH_COST := 2

var _infections: InfectionRepository
var _can_listen: CanListenHandler


func _init(infections: InfectionRepository, can_listen: CanListenHandler) -> void:
	_infections = infections
	_can_listen = can_listen


func handle(explorer_id: int, gift: CardType) -> void:
	if not _can_listen.handle(explorer_id, gift):
		return
	_infections.grow(explorer_id, gift)
	EventBus.publish(InfectionSpreadEvent.new(explorer_id, _infections.level_of(explorer_id), HEALTH_COST, gift))
