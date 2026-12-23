extends GutTest

var _actors: ActorRepository
var _move: MoveActorHandler
var _id: int
var _events: Array[GameEvent] = []


func before_each() -> void:
	EventBus.clear()
	_events.clear()
	for type: Script in [ActorStartedWalkingEvent, ActorStoppedWalkingEvent, ActorTurnedEvent] as Array[Script]:
		EventBus.subscribe(type, func(event: GameEvent) -> void: _events.append(event))
	_actors = ActorRepository.new()
	_move = MoveActorHandler.new(_actors, GetPaceHandler.new(_actors))
	_id = AddExplorerHandler.new(_actors).handle(Vector2.ZERO, 4, StartingKit.new())


func after_all() -> void:
	EventBus.clear()


func test_goes_at_its_speed_in_every_direction() -> void:
	for direction: Vector2 in [Vector2.RIGHT, Vector2(1, 1), Vector2(-3, 1)] as Array[Vector2]:
		assert_almost_eq(_move.handle(_id, direction).length(), 4.0, 0.001)


func test_without_direction_stays_still() -> void:
	assert_eq(_move.handle(_id, Vector2.ZERO), Vector2.ZERO)
	assert_eq(_events.size(), 0)


func test_walking_is_told_once_not_every_frame() -> void:
	_move.handle(_id, Vector2(1, 1))
	_move.handle(_id, Vector2(1, 1))

	assert_eq(_events.size(), 1)
	assert_is(_events[0], ActorStartedWalkingEvent)


func test_stopping_is_told_once() -> void:
	_move.handle(_id, Vector2(1, 1))
	_move.handle(_id, Vector2.ZERO)
	_move.handle(_id, Vector2.ZERO)

	assert_eq(_events.size(), 2)
	assert_is(_events[1], ActorStoppedWalkingEvent)


func test_turning_tells_the_new_direction() -> void:
	_move.handle(_id, Vector2(-1, 0.1))

	assert_is(_events[0], ActorTurnedEvent)
	assert_eq((_events[0] as ActorTurnedEvent).facing, Vector2i(-1, 0))


func test_everybody_goes_slower_on_the_stairs() -> void:
	var access := GroundAccess.new()
	access.foot = Vector2(2, 0)
	access.top = Vector2(1, 0)
	var kind := ThingKind.new()
	kind.raised = RaisedGround.new()
	kind.raised.accesses = [access]
	var map := MapData.new(20)
	map.things.append(ThingPlacement.new(kind, Vector2(10, 10)))
	var pace := GetPaceHandler.new(_actors)
	pace.open(map)
	assert_eq(pace.handle(_actors.add(ActorData.new(Vector2(11.5, 10), 4))), GetPaceHandler.ON_A_SLOPE)
	assert_eq(pace.handle(_actors.add(ActorData.new(Vector2(13, 10), 4))), 1.0)
