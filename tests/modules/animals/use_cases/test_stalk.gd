extends GutTest
## Acechar escondido: vale para cualquiera que tenga `Pounces From` en su ficha.

const HERE := Vector2(20, 20)

class Healthy:
	extends GetHealthHandler

	func _init() -> void:
		pass

	func handle(_id: int) -> int:
		return 20


var _actors: ActorRepository
var _animals: AnimalRepository
var _guide: GuideAnimalHandler
var _mood: GetMoodHandler
var _me: int
var _animal: int
var _type: AnimalType
var _map: MapData
var _lurked: Array[AnimalLurkedEvent] = []
var _pounced: Array[AnimalPouncedEvent] = []


func before_each() -> void:
	EventBus.clear()
	_lurked.clear()
	_pounced.clear()
	EventBus.subscribe(AnimalLurkedEvent, func(event: AnimalLurkedEvent) -> void: _lurked.append(event))
	EventBus.subscribe(AnimalPouncedEvent, func(event: AnimalPouncedEvent) -> void: _pounced.append(event))
	_actors = ActorRepository.new()
	_animals = AnimalRepository.new()
	_me = _actors.add(ActorData.new(HERE, 4))
	_animals.explorers = [_me]
	_map = MapData.new(40)
	_animals.map = _map
	var grid := WalkGrid.new()
	grid.open(_map)
	_guide = GuideAnimalHandler.new(
		_animals, GetPositionHandler.new(_actors), GetPaceHandler.new(_actors), GetDayHandler.new(DayData.new()),
		GetCampHandler.new(CampData.new()), Steering.new(FindWayHandler.new(grid), RandomNumberGenerator.new()),
		Healthy.new(), RandomNumberGenerator.new())
	_mood = GetMoodHandler.new(_animals)
	_type = AnimalType.new()
	_type.sight = 9
	_type.pounces_from = 3
	_animal = _actors.add(ActorData.new(HERE + Vector2(8, 0), 4))
	_animals.add(_animal, AnimalData.new(_type))


func after_all() -> void:
	EventBus.clear()


func test_it_creeps_hidden_and_pounces_when_close() -> void:
	_grow_grass(HERE + Vector2(-9, -4), HERE + Vector2(9, 4))
	_walk(0.05)
	assert_eq(_mood.handle(_animal), Mood.Kind.LURKING)
	assert_eq(_lurked.size(), 1)
	_walk(0.5)
	assert_true(_mood.is_hidden(_animal))

	var pounced_at := 0.0
	for i in 1200:
		_walk(0.05)
		if not _pounced.is_empty():
			pounced_at = _distance()
			break
	assert_between(pounced_at, 2.4, 3.2, "salta de cerca, no encima")
	assert_eq(_mood.handle(_animal), Mood.Kind.CHASING)
	assert_false(_mood.is_hidden(_animal))


func test_without_tall_grass_it_chases_as_always() -> void:
	_walk(0.05)

	assert_eq(_mood.handle(_animal), Mood.Kind.CHASING)
	assert_eq(_lurked.size(), 0)


func test_one_that_does_not_pounce_never_hides() -> void:
	_type.pounces_from = 0
	_grow_grass(HERE + Vector2(-9, -4), HERE + Vector2(9, 4))
	_walk(0.05)

	assert_eq(_mood.handle(_animal), Mood.Kind.CHASING)


func test_once_it_jumped_it_does_not_hide_again() -> void:
	_grow_grass(HERE + Vector2(-9, -4), HERE + Vector2(9, 4))
	_actors.get_actor(_animal).position = HERE + Vector2(2.5, 0)
	_walk(0.05)
	assert_eq(_mood.handle(_animal), Mood.Kind.CHASING)
	_actors.get_actor(_animal).position = HERE + Vector2(5, 0)
	_walk(0.05)

	assert_eq(_mood.handle(_animal), Mood.Kind.CHASING)


func test_it_stays_in_its_grass_so_going_around_is_enough() -> void:
	_grow_grass(HERE + Vector2(6, -2), HERE + Vector2(10, 2))
	for i in 600:
		_walk(0.05)

	assert_eq(_pounced.size(), 0)
	assert_eq(_mood.handle(_animal), Mood.Kind.LURKING)
	assert_eq(_map.terrain_at(Vector2i(_actors.get_actor(_animal).position.floor())), Terrain.Kind.TALL_GRASS)


func _walk(seconds: float) -> void:
	for i in maxi(1, roundi(seconds / 0.05)):
		_actors.get_actor(_animal).position += _guide.handle(_animal, 0.05) * 0.05


func _distance() -> float:
	return _actors.get_actor(_animal).position.distance_to(HERE)


func _grow_grass(from: Vector2, to: Vector2) -> void:
	for x in range(int(from.x), int(to.x) + 1):
		for y in range(int(from.y), int(to.y) + 1):
			_map.set_terrain(Vector2i(x, y), Terrain.Kind.TALL_GRASS)
