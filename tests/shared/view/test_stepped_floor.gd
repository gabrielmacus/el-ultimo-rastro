extends GutTest
## El piso responde a cualquiera que lo pise, y solo donde corresponde.

var _map: Node2D
var _floor: SteppedFloor
var _kind := FloorKind.Kind.DIRT


func before_each() -> void:
	_kind = FloorKind.Kind.DIRT
	_map = add_child_autofree(Node2D.new())
	_floor = SteppedFloor.new()
	_floor.kind_of = func(_place: Vector2) -> FloorKind.Kind: return _kind
	_map.add_child(_floor)


func test_who_reads_tracks_sees_them_longer_and_on_the_grass_too() -> void:
	_floor.is_read = true
	SteppedFloor.step(get_tree(), Vector2.ZERO)
	_kind = FloorKind.Kind.GRASS
	SteppedFloor.step(get_tree(), Vector2(200, 200))
	_floor._process(SteppedFloor.FADES + 1)
	assert_eq(_floor.count_prints(), 2)
	_floor._process(SteppedFloor.READ_FADES)
	assert_eq(_floor.count_prints(), 0)


func test_only_dirt_keeps_the_footprints() -> void:
	_floor.add_litter(Rect2(100, 100, 40, 20))
	SteppedFloor.step(get_tree(), Vector2.ZERO)
	assert_eq(_floor.count_prints(), 1)
	SteppedFloor.step(get_tree(), Vector2(120, 110))
	_kind = FloorKind.Kind.GRASS
	SteppedFloor.step(get_tree(), Vector2.ZERO)
	assert_eq(_floor.count_prints(), 1, "ni sobre las hojas ni sobre el pasto")


func test_leaves_are_only_where_they_are_drawn() -> void:
	_floor.add_litter(Rect2(100, 100, 40, 20))
	assert_eq(SteppedFloor.kind_at(get_tree(), Vector2(120, 110)), FloorKind.Kind.LITTER)
	assert_eq(SteppedFloor.kind_at(get_tree(), Vector2(102, 102)), FloorKind.Kind.DIRT, "en la esquina no hay hojas")


func test_on_top_of_something_raised_the_floor_is_hard() -> void:
	var raised := RaisedFloor.new()
	raised.ground = RaisedGround.new()
	raised.ground.outline = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	_map.add_child(raised)
	assert_eq(SteppedFloor.kind_at(get_tree(), Vector2.ZERO), FloorKind.Kind.HARD)


func test_footprints_go_away() -> void:
	SteppedFloor.step(get_tree(), Vector2.ZERO)
	_floor._process(SteppedFloor.FADES + 0.1)
	assert_eq(_floor.count_prints(), 0)
