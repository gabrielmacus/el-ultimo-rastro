class_name ChooseOptionHandler
extends RefCounted
## Elegir qué hacer en un lugar. Pasa una de las cosas posibles, y el lugar no se puede volver a visitar.

var _places: PlaceRepository
var _can_choose: CanChooseHandler
var _random: RandomNumberGenerator


func _init(places: PlaceRepository, can_choose: CanChooseHandler, random: RandomNumberGenerator) -> void:
	_places = places
	_can_choose = can_choose
	_random = random


func handle(option: PlaceOption) -> void:
	if not _can_choose.handle(option):
		return
	_places.outcome = _pick(option.outcomes)
	if _places.outcome.opens_way or not _places.current.type.is_guarded:
		_places.remove(_places.current)
	EventBus.publish(OptionChosenEvent.new(_places.visitor_id, _places.current, option, _places.outcome))


func _pick(outcomes: Array[PlaceOutcome]) -> PlaceOutcome:
	var weights := PackedFloat32Array()
	for outcome in outcomes:
		weights.append(outcome.weight)
	return outcomes[_random.rand_weighted(weights)]
