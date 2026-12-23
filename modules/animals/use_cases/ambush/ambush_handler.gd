class_name AmbushHandler
extends RefCounted
## Un animal esperaba en un lugar: aparece ahí y alcanza a quien se iba.

var _animals: AnimalRepository
var _add_actor: AddActorHandler
var _company: Company


func _init(animals: AnimalRepository, add_actor: AddActorHandler, company: Company) -> void:
	_animals = animals
	_add_actor = add_actor
	_company = company


func handle(event: PlaceLeftEvent) -> void:
	if event.outcome == null or event.outcome.ambush == null:
		return
	var type := event.outcome.ambush
	var id := _add_actor.handle(event.place.position, type.chase_speed)
	_animals.add(id, AnimalData.new(type))
	EventBus.publish(AnimalAppearedEvent.new(id, type, event.place.position))
	var ally := _company.ally_against([id], event.explorer_id)
	EventBus.publish(ExplorerCaughtEvent.new(
		event.explorer_id, {id: type}, [], ally, null if ally == 0 else _animals.get_animal(ally).type))
