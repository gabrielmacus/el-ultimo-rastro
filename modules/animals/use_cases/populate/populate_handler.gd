class_name PopulateHandler
extends RefCounted
## Pone en el mapa un animal de cada tipo que falte: al empezar, y cada mañana si se venció al anterior.

const NEAREST := 14.0    # metros hasta un explorador
const FARTHEST := 26.0   # metros
const ATTEMPTS := 500

var _animals: AnimalRepository
var _add_actor: AddActorHandler
var _get_position: GetPositionHandler
var _random: RandomNumberGenerator


func _init(
		animals: AnimalRepository, add_actor: AddActorHandler, get_position: GetPositionHandler,
		random: RandomNumberGenerator,
) -> void:
	_animals = animals
	_add_actor = add_actor
	_get_position = get_position
	_random = random


func handle() -> void:
	for type in _animals.types:
		if not _animals.has_type(type):
			_place(type)


func _place(type: AnimalType) -> void:
	for attempt in ATTEMPTS:
		var cell := Vector2i(_random.randi_range(0, _animals.map.size - 1), _random.randi_range(0, _animals.map.size - 1))
		var position := Vector2(cell) + Vector2(0.5, 0.5)
		if not _animals.map.is_walkable(cell) or not _is_far_enough(position):
			continue
		var id := _add_actor.handle(position, type.chase_speed)
		_animals.add(id, AnimalData.new(type))
		EventBus.publish(AnimalAppearedEvent.new(id, type, position))
		return


func _is_far_enough(position: Vector2) -> bool:
	for explorer_id in _animals.explorers:
		var distance := _get_position.handle(explorer_id).distance_to(position)
		if distance < NEAREST or distance > FARTHEST:
			return false
	return true
