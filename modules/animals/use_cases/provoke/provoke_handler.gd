class_name ProvokeHandler
extends RefCounted
## Lo que el explorador hizo en un lugar vigilado los enojó: lo atacan todos los que lo cuidan.

var _animals: AnimalRepository
var _get_position: GetPositionHandler
var _company: Company


func _init(animals: AnimalRepository, get_position: GetPositionHandler, company: Company) -> void:
	_animals = animals
	_get_position = get_position
	_company = company


func handle(event: PlaceLeftEvent) -> void:
	if event.outcome == null or not event.outcome.angers:
		return
	var pack: Dictionary[int, AnimalType] = {}
	var guards := _animals.ids().filter(func(id: int) -> bool: return _animals.get_animal(id).is_posted)
	guards.sort_custom(func(one: int, other: int) -> bool: return _distance(one, event.explorer_id) < _distance(other, event.explorer_id))
	for id: int in guards.slice(0, GuideAnimalHandler.PACK):
		pack[id] = _animals.get_animal(id).type
	if pack.is_empty():
		return
	var ally := _company.ally_against(pack.keys(), event.explorer_id)
	EventBus.publish(ExplorerCaughtEvent.new(
		event.explorer_id, pack, [], ally, null if ally == 0 else _animals.get_animal(ally).type))


func _distance(id: int, explorer_id: int) -> float:
	return _get_position.handle(id).distance_to(_get_position.handle(explorer_id))
