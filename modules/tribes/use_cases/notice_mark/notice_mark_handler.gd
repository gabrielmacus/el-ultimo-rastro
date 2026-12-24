class_name NoticeMarkHandler
extends RefCounted
## La primera vez que uno tiene cerca al explorador le mira la marca. Los que cuidan a la planta la reconocen siempre; los demás, cuando ya
## se nota.

const FROM := 6.0   # metros

var _tribes: TribeRepository
var _get_position: GetPositionHandler
var _get_infection: GetInfectionHandler
var _noticed: Dictionary[int, bool] = {}


func _init(tribes: TribeRepository, get_position: GetPositionHandler, get_infection: GetInfectionHandler) -> void:
	_tribes = tribes
	_get_position = get_position
	_get_infection = get_infection


func handle(id: int, explorer_id: int) -> void:
	var tribe := _tribes.tribe_of(id)
	if tribe == null or _noticed.has(id) or _get_position.handle(id).distance_to(_get_position.handle(explorer_id)) > FROM:
		return
	if _get_infection.handle(explorer_id) >= (1 if tribe.bond == Bond.Kind.TENDS else GetAttitudeHandler.SHOWS):
		_noticed[id] = true
		EventBus.publish(MarkNoticedEvent.new(id, explorer_id))
