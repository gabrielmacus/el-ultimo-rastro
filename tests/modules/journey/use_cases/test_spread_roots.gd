extends GutTest
## Las raíces en el piso son señales de la planta: se juntan cerca de la raíz madre y cambian con la tierra.

const SIZE := 60
const HEART := Vector2(45, 45)
const RUIN := Vector2(10, 40)

var _heart := ThingKind.new()
var _ruin := ThingKind.new()
var _soil := RootSoil.new()


func test_the_closer_to_the_mother_root_the_more_there_are() -> void:
	var patches := _spread(_map())
	assert_gt(_around(patches, HEART), _around(patches, Vector2(15, 15)) * 2)


func test_there_are_more_around_a_ruin() -> void:
	var map := _map()
	var without := _around(_spread(map), RUIN)
	map.things.append(ThingPlacement.new(_ruin, RUIN))
	assert_gt(_around(_spread(map), RUIN), without)


func test_wherever_one_stands_there_is_one_in_sight() -> void:
	var patches := _spread(_map())
	for x in range(0, SIZE, 3):
		for y in range(0, SIZE, 3):
			var near := patches.any(func(patch: RootPatch) -> bool:
				return patch.position.distance_to(Vector2(x, y)) <= _soil.far_gap + 1.5)
			assert_true(near, "nada cerca de %d, %d" % [x, y])


func test_the_sap_runs_towards_the_mother_root() -> void:
	for patch in _spread(_map()):
		assert_gt(patch.toward.dot(patch.position.direction_to(HEART)), 0.9)


func test_they_never_grow_where_nobody_can_walk() -> void:
	var map := _map()
	for x in SIZE:
		map.set_terrain(Vector2i(x, 30), Terrain.Kind.WATER)
	for patch in _spread(map):
		assert_true(map.is_walkable(Vector2i(patch.position.floor())))


func test_the_same_map_has_the_same_roots() -> void:
	var places := func(patches: Array[RootPatch]) -> Array:
		return patches.map(func(patch: RootPatch) -> Vector2: return patch.position)
	assert_eq(places.call(_spread(_map())), places.call(_spread(_map())))


func test_each_land_has_its_own_roots() -> void:
	var soils: Array[RootSoil] = []
	for bond: Bond.Kind in [Bond.Kind.HIDES, Bond.Kind.TENDS, Bond.Kind.BURNS] as Array[Bond.Kind]:
		var soil := RootSoil.new()
		soil.bond = bond
		soils.append(soil)
	var tribes := TribeRepository.new()
	var handler := SpreadRootsHandler.new(GetHostHandler.new(tribes))
	assert_eq(handler.soil_of(soils), soils[0], "sin dueña, la primera")
	tribes.owner = TribeType.new()
	tribes.owner.bond = Bond.Kind.BURNS
	assert_eq(handler.soil_of(soils), soils[2])


func _spread(map: MapData) -> Array[RootPatch]:
	return SpreadRootsHandler.new(GetHostHandler.new(TribeRepository.new())).handle(map, _heart, [_ruin], _soil)


func _around(patches: Array[RootPatch], place: Vector2) -> int:
	return patches.filter(func(patch: RootPatch) -> bool: return patch.position.distance_to(place) < 6).size()


func _map() -> MapData:
	var map := MapData.new(SIZE)
	map.start = Vector2(5, 5)
	map.things.append(ThingPlacement.new(_heart, HEART))
	return map
