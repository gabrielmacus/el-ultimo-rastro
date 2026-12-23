extends GutTest
## Una superficie elevada: se sube solo por sus accesos, y de a poco.

const CENTER := Vector2(10, 10)

var _ground: RaisedGround
var _grid: WalkGrid


func before_each() -> void:
	_ground = RaisedGround.new()
	for i in 16:
		_ground.outline.append(Vector2.from_angle(TAU * i / 16) * 1.7)
	_ground.accesses = [_access(Vector2.DOWN), _access(Vector2.RIGHT)]
	_grid = WalkGrid.new()
	_grid.open(MapData.new(20))
	for wall in _ground.walls():
		_grid.add(Transform2D(0, CENTER) * wall)


func test_the_height_never_jumps_on_the_way_up_or_down() -> void:
	for toward: Vector2 in [Vector2.DOWN, Vector2.RIGHT]:
		for aside: float in [-0.4, 0.0, 0.4]:
			var before := 0.0
			for i in 60:
				var place := toward * (3 - i * 0.05) + toward.orthogonal() * aside
				var height := _ground.height_at(place)
				assert_almost_eq(height, before, 0.03, str(place))
				before = height
			assert_eq(before, _ground.height, "arriba")


func test_the_edge_stops_from_both_sides_except_at_the_accesses() -> void:
	for i in 24:
		var toward := Vector2.from_angle(TAU * i / 24)
		var opens := toward.is_equal_approx(Vector2.DOWN) or toward.is_equal_approx(Vector2.RIGHT)
		if not opens and (absf(toward.x) < 0.4 and toward.y > 0 or absf(toward.y) < 0.4 and toward.x > 0):
			continue   # rozando la escalera
		assert_eq(_grid.is_clear(CENTER + toward * 3.2, CENTER), opens, "subir desde %s" % toward)
		assert_eq(_grid.is_clear(CENTER, CENTER + toward * 3.2), opens, "bajar hacia %s" % toward)


func test_nobody_stands_with_the_feet_half_on_the_stone() -> void:
	for x in range(-60, 61):
		for y in range(-60, 61):
			var place := Vector2(x, y) * 0.05
			if _ground.height_at(place) > 0 or not _grid.is_clear(CENTER + place, CENTER + place + Vector2(0.001, 0)):
				continue
			# Lo que se dibuja ahí, si no fuera el piso, sería la piedra
			var on_top := place - IsoProjection.behind(_ground.height)
			assert_false(Geometry2D.is_point_in_polygon(on_top, _ground.outline), "atrás, en %s" % place)


func test_who_goes_up_finds_the_way_around_to_an_access() -> void:
	var find := FindWayHandler.new(_grid)
	for from: Vector2 in [Vector2(-3.5, 0), Vector2(0, -3.5), Vector2(-2.5, -2.5), Vector2(3, 3)]:
		var place := CENTER + from
		var climbed := false
		for i in 200:
			place = place.move_toward(find.handle(place, CENTER), 0.1)
			climbed = climbed or _ground.is_slope(place - CENTER)
		assert_almost_eq(place, CENTER, Vector2.ONE * 0.1, str(from))
		assert_true(climbed, str(from))


func _access(toward: Vector2) -> GroundAccess:
	var access := GroundAccess.new()
	access.top = toward * 1.6
	access.foot = toward * 2.6
	return access
