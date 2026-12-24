extends GutTest
## Para pasar de zona hace falta una flor de luna, o mucho esfuerzo. Se prueba con el mapa de verdad, en muchos mapas.

const SEEDS := 40

var _view: MapView
var _map: MapData
var _grid: WalkGrid
var _opened: Dictionary[int, Array] = {}   # cada mapa con su grilla: armarlos es lo que más tarda


func before_all() -> void:
	EventBus.clear()
	ActorsModule.register()
	WorldModule.register()
	EventBus.subscribe(MapGeneratedEvent, func(event: MapGeneratedEvent) -> void: _map = event.map)
	_view = (load("res://modules/world/view/map.tscn") as PackedScene).instantiate()


func after_all() -> void:
	_view.free()
	EventBus.clear()


func test_there_is_always_a_moon_flower_to_be_found_aside() -> void:
	var times: Array[float] = []
	var marked := 0
	for map_seed in range(1, SEEDS + 1):
		_open(map_seed)
		var ruins := _all_of(&"moon_ruin")
		assert_gt(ruins.size(), 0, "mapa %d: sin flor" % map_seed)
		var root: Vector2 = _all_of(&"mother_root")[0]
		for goal: Vector2 in ruins + ([root] as Array[Vector2]):
			assert_lt(_grid.way(_map.start, goal)[-1].distance_to(goal), 3.0, "mapa %d: no se llega a %s" % [map_seed, goal])
		times.append((_walk(_map.start, ruins[0]) + _walk(ruins[0], root)) / _walk(_map.start, root))
		marked += int(_all_of(&"old_column").size() >= 3)
	times.sort()
	assert_gt(times[SEEDS / 2], 2.0, "ir a buscarla lleva por lo menos el doble que ir derecho")
	assert_gt(times[0], 1.3, "y nunca queda de paso")
	assert_eq(marked, SEEDS, "siempre hay columnas sueltas que llevan hacia ella")


func test_nothing_plugs_the_way_from_one_nook_to_the_next() -> void:
	for map_seed in range(1, SEEDS + 1):
		_open(map_seed)
		for area in _map.areas:
			for next: ZoneArea in area.links:
				assert_lt(_walk(area.center, next.center), area.center.distance_to(next.center) * 1.7 + 4,
					"mapa %d: de %s a %s hay que dar toda la vuelta" % [map_seed, area.center, next.center])


func _walk(from: Vector2, to: Vector2) -> float:
	var way := _grid.way(from, to)
	var meters := 0.0
	for i in range(1, way.size()):
		meters += way[i - 1].distance_to(way[i])
	return meters


## De día y de noche hay algo que no pide nada que haya que encontrar: nadie queda trabado.
func test_there_is_always_a_way_that_asks_for_nothing_to_find() -> void:
	var root: PlaceType = load("res://modules/places/definitions/mother_root.tres")
	var flower: ResourceType = load("res://modules/gathering/definitions/resources/moon_flower.tres")
	for hour: PlaceOption.Hour in [PlaceOption.Hour.DAY, PlaceOption.Hour.NIGHT] as Array[PlaceOption.Hour]:
		var free := root.options.filter(func(option: PlaceOption) -> bool:
			return option.watch != PlaceOption.Watch.ALONE and option.hour == hour and option.resources.is_empty() and option.earned == 0)
		assert_eq(free.size(), 1)
	assert_true(root.options.any(func(option: PlaceOption) -> bool: return option.resources == ({flower: 1} as Dictionary[ResourceType, int])))
	assert_false(StoryText.read(root.text).contains("flor"), "la flor es una manera más, no la llave")
	for option in root.options:
		assert_true(option.outcomes.all(func(outcome: PlaceOutcome) -> bool: return outcome.opens_way or outcome.angers))


func _open(map_seed: int) -> void:
	if _opened.has(map_seed):
		_map = _opened[map_seed][0]
		_grid = _opened[map_seed][1]
		return
	WorldModule.generate_map.handle(map_seed, _view.size, _view.things.keys(), _view.areas, _view.places)
	_grid = WalkGrid.new()
	_opened[map_seed] = [_map, _grid]
	_grid.open(_map)
	for thing in _map.things:
		for outline in thing.outlines():
			_grid.add(outline)


func _all_of(id: StringName) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for thing in _map.things:
		if thing.kind.id == id:
			found.append(thing.position)
	return found
