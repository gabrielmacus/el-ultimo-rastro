extends GutTest
## Las raíces en el piso son señales de la planta: se juntan cerca de la raíz madre y cambian con la tierra.

const SIZE := 60
const HEART := Vector2(45, 45)
const RUIN := Vector2(10, 40)

var _heart := ThingKind.new()
var _ruin := ThingKind.new()
var _soil := RootSoil.new()


func test_the_closer_to_the_mother_root_the_more_there_are() -> void:
	var stretches := _spread(_map())
	assert_gt(_around(stretches, HEART), _around(stretches, Vector2(15, 15)) * 2)
	assert_gt(_meters(stretches.filter(func(stretch: RootStretch) -> bool: return stretch.strength > 0.5)),
		_meters(stretches.filter(func(stretch: RootStretch) -> bool: return stretch.strength <= 0.5)))


func test_one_reaches_each_ruin() -> void:
	var map := _map()
	map.things.append(ThingPlacement.new(_ruin, RUIN))
	assert_true(_spread(map).any(func(stretch: RootStretch) -> bool: return stretch.points[0].distance_to(RUIN) < 2))


func test_wherever_one_stands_there_is_one_not_far() -> void:
	var stretches := _spread(_map())
	for x in range(6, SIZE - 6, 4):
		for y in range(6, SIZE - 6, 4):
			var near := stretches.any(func(stretch: RootStretch) -> bool:
				return stretch.points[0].distance_to(Vector2(x, y)) <= 16)
			assert_true(near, "nada cerca de %d, %d" % [x, y])


func test_the_sap_runs_towards_the_mother_root() -> void:
	var goes := 0
	var stretches := _spread(_map())
	for stretch in stretches:
		goes += int(stretch.points[-1].distance_to(HEART) < stretch.points[0].distance_to(HEART))
	assert_gt(goes, stretches.size() * 0.9)


func test_they_come_out_of_the_mother_root() -> void:
	var born := _spread(_map()).filter(func(stretch: RootStretch) -> bool: return stretch.points[-1].distance_to(HEART) < 1.5)
	assert_gte(born.size(), SpreadRootsHandler.SPOKES)


func test_they_never_grow_where_nobody_can_walk() -> void:
	var map := _map()
	for x in SIZE:
		map.set_terrain(Vector2i(x, 30), Terrain.Kind.WATER)
	for stretch in _spread(map):
		for point in stretch.points:
			assert_true(map.is_walkable(Vector2i(point.floor())))


func test_the_same_map_has_the_same_roots() -> void:
	var places := func(stretches: Array[RootStretch]) -> Array:
		return stretches.map(func(stretch: RootStretch) -> Vector2: return stretch.points[0])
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


func _spread(map: MapData) -> Array[RootStretch]:
	return SpreadRootsHandler.new(GetHostHandler.new(TribeRepository.new())).handle(map, _heart, [_ruin], _soil)


func _around(stretches: Array[RootStretch], place: Vector2) -> int:
	return stretches.filter(func(stretch: RootStretch) -> bool: return stretch.points[0].distance_to(place) < 6).size()


func _meters(stretches: Array) -> float:
	return stretches.reduce(func(sum: float, stretch: RootStretch) -> float: return sum + stretch.points.size(), 0.0)


func _map() -> MapData:
	var map := MapData.new(SIZE)
	map.start = Vector2(5, 5)
	map.things.append(ThingPlacement.new(_heart, HEART))
	return map
