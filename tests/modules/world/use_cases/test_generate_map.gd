extends GutTest

const SIZE := 60

var _map: MapData
var _tree: ThingKind
var _spring: ThingKind


func before_each() -> void:
	EventBus.clear()
	EventBus.subscribe(MapGeneratedEvent, func(event: MapGeneratedEvent) -> void: _map = event.map)
	_tree = ThingKind.new()
	_tree.chances = {Terrain.Kind.GRASS: 0.05, Terrain.Kind.TALL_GRASS: 0.2}
	_tree.spacing = 2.2
	_spring = ThingKind.new()
	_spring.chances = {Terrain.Kind.WATER: 1.0}
	_spring.spacing = 0
	_spring.only_on_shore = true


func after_all() -> void:
	EventBus.clear()


func test_same_seed_gives_the_same_map() -> void:
	_generate(5)
	var first := _map
	_generate(5)

	assert_eq(_drawing(_map), _drawing(first))
	assert_eq(_map.things.size(), first.things.size())
	assert_eq(_map.things[-1].position, first.things[-1].position)


func test_other_seed_gives_another_map() -> void:
	_generate(5)
	var first := _drawing(_map)
	_generate(6)

	assert_ne(_drawing(_map), first)


func test_every_place_to_walk_can_be_reached() -> void:
	for map_seed in range(1, 61):
		_generate(map_seed)
		var walkable := _walkable_cells()
		assert_gt(walkable.size(), SIZE * SIZE * 0.6, "mapa %d: el puente no une las dos orillas" % map_seed)
		assert_eq(_reachable_from_start().size(), walkable.size(), "mapa %d" % map_seed)


func test_there_is_always_a_river() -> void:
	for map_seed in range(1, 21):
		_generate(map_seed)
		var water := 0
		for x in SIZE:
			for y in SIZE:
				if _map.terrain_at(Vector2i(x, y)) == Terrain.Kind.WATER:
					water += 1
		assert_gt(water, SIZE, "mapa %d: falta el río" % map_seed)


func test_things_respect_terrain_and_spacing() -> void:
	_generate(3)
	var trees := _map.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind == _tree)
	assert_gt(trees.size(), 20)
	for thing: ThingPlacement in trees:
		assert_true(_tree.chances.has(_map.terrain_at(Vector2i(thing.position.floor()))))
		for other: ThingPlacement in trees:
			if other != thing and other.position.distance_to(thing.position) < _tree.spacing:
				fail_test("dos cosas pegadas en %s" % thing.position)


func test_unique_places_are_where_they_should() -> void:
	var ruin := ThingKind.new()
	ruin.amount = 2
	ruin.far_from_start = 15
	ruin.spacing = 12
	ruin.clearing = 3
	for map_seed in range(1, 41):
		GenerateMapHandler.new().handle(map_seed, SIZE, [ruin, _tree])
		var ruins := _map.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind == ruin)
		assert_eq(ruins.size(), 2, "mapa %d" % map_seed)
		for thing: ThingPlacement in ruins:
			assert_true(_map.is_walkable(Vector2i(thing.position.floor())))
			assert_gte(thing.position.distance_to(_map.start), 15.0)
		for thing: ThingPlacement in _map.things.slice(2):
			assert_gte(thing.position.distance_to(_map.things[0].position), 3.0)


func test_shore_things_can_be_reached_from_land() -> void:
	_generate(3)
	var springs := _map.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind == _spring)
	assert_gt(springs.size(), 20)
	for thing: ThingPlacement in springs:
		var cell := Vector2i(thing.position.floor())
		assert_true(GenerateMapHandler.SIDES.any(func(side: Vector2i) -> bool: return _map.is_walkable(cell + side)))


func _generate(map_seed: int) -> void:
	GenerateMapHandler.new().handle(map_seed, SIZE, [_tree, _spring] as Array[ThingKind])


func _drawing(map: MapData) -> String:
	var text := ""
	for y in map.size:
		for x in map.size:
			text += str(map.terrain_at(Vector2i(x, y)))
	return text


func _walkable_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in SIZE:
		for y in SIZE:
			if _map.is_walkable(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	return cells


func _reachable_from_start() -> Array[Vector2i]:
	var reached: Array[Vector2i] = [Vector2i(_map.start)]
	var seen: Dictionary[Vector2i, bool] = {reached[0]: true}
	var index := 0
	while index < reached.size():
		for side in GenerateMapHandler.SIDES:
			var next := reached[index] + side
			if _map.is_walkable(next) and not seen.has(next):
				seen[next] = true
				reached.append(next)
		index += 1
	return reached
