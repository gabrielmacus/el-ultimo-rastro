extends GutTest
## La sala de las paredes que se cierran: se traba con alguien en el medio, siempre da tiempo, hay dos maneras de frenarla y
## aplasta a cualquiera.

const SEEDS := 100
const LIFE := 20

var _type: RuinType = load("res://modules/ruins/definitions/buried_ruin.tres")
var _ruins: RuinRepository
var _actors: ActorRepository
var _health: HealthRepository
var _run: RunChamberHandler
var _use: UseMechanismHandler
var _offer: OfferMechanismsHandler
var _me: int
var _other: int
var _struck: Array[ActorStruckEvent] = []
var _left: Array[RuinLeftEvent] = []
var _freed: Array[ChamberFreedEvent] = []
var _listening: Array[RefCounted] = []


func before_each() -> void:
	EventBus.clear()
	_struck.clear()
	_left.clear()
	_freed.clear()
	_ruins = RuinRepository.new()
	_actors = ActorRepository.new()
	_health = HealthRepository.new()
	_me = _actors.add(ActorData.new(Vector2.ZERO, 4))
	_other = _actors.add(ActorData.new(Vector2.ZERO, 4))
	for id: int in [_me, _other]:
		_health.add(id, LIFE)
	_ruins.explorers = [_me]
	_ruins.others = [_other]
	var get_health := GetHealthHandler.new(_health)
	_run = RunChamberHandler.new(_ruins, GetPositionHandler.new(_actors), get_health)
	_use = UseMechanismHandler.new(_ruins)
	_offer = OfferMechanismsHandler.new(_ruins)
	var crawl := CrawlOutHandler.new(_ruins, get_health)
	_listening = [crawl]
	EventBus.subscribe(ActorStruckEvent, func(event: ActorStruckEvent) -> void:
		_struck.append(event)
		_health.change(event.actor_id, -event.damage))
	EventBus.subscribe(ActorStruckEvent, crawl.handle)
	EventBus.subscribe(RuinLeftEvent, func(event: RuinLeftEvent) -> void: _left.append(event))
	EventBus.subscribe(ChamberFreedEvent, func(event: ChamberFreedEvent) -> void: _freed.append(event))


func after_all() -> void:
	EventBus.clear()


func test_it_waits_until_someone_is_in_the_middle() -> void:
	var ruin := _dig(1)
	var chamber := ruin.chamber
	_stand(chamber.center - chamber.along * 2.4)
	_wait(5)
	assert_eq(chamber.state, ChamberData.State.WAITING, "en la puerta todavía se puede volver")
	_stand(chamber.center)
	_wait(0.1)
	assert_eq(chamber.state, ChamberData.State.CLOSING)
	for cell in chamber.doors:
		assert_false(ruin.map.is_walkable(cell), "las puertas se trabaron")


func test_others_do_not_set_it_off() -> void:
	var ruin := _dig(1)
	ruin.inside.clear()
	_actors.get_actor(_other).position = ruin.chamber.center
	_wait(5)
	assert_eq(ruin.chamber.state, ChamberData.State.WAITING)


func test_the_walls_warn_and_then_take_floor() -> void:
	var ruin := _close(1)
	var chamber := ruin.chamber
	_wait(_type.walls.warns_for - 0.3)
	assert_eq(chamber.half, chamber.half_wide, "primero tiembla")
	_wait(10)
	assert_lt(chamber.half, chamber.half_wide - 1)
	assert_false(ruin.is_floor(chamber.center + chamber.across * (chamber.half_wide - 0.5)))
	assert_true(ruin.is_floor(chamber.center))


func test_the_lever_with_the_drawn_word_stops_them() -> void:
	var ruin := _close(2)
	_wait(8)
	_pull(ruin, true)
	assert_eq(_freed.size(), 1)
	assert_false(_freed[0].is_jammed)
	for cell in ruin.chamber.doors:
		assert_true(ruin.map.is_walkable(cell))
	_wait(10)
	assert_eq(ruin.chamber.half, ruin.chamber.half_wide, "vuelven a su lugar")
	assert_eq(ruin.chamber.state, ChamberData.State.OPENING, "y no se cierra dos veces")


func test_a_wrong_lever_hurries_them_and_only_one_is_right() -> void:
	var ruin := _close(2)
	assert_eq(ruin.chamber.mechanisms.filter(func(one: MechanismData) -> bool: return one.is_right).size(), 1)
	_pull(ruin, false)
	assert_gt(ruin.chamber.hurry, 1.0)
	var before := ruin.chamber.half
	_wait(0.15)
	assert_lt(ruin.chamber.half, before - UseMechanismHandler.LURCH, "pegan un tirón en el momento")
	assert_eq(ruin.chamber.state, ChamberData.State.CLOSING)


func test_the_column_jams_them() -> void:
	var ruin := _close(3)
	_use_it(ruin.chamber.column())
	assert_eq(_freed.size(), 0, "recién cuando la alcanzan")
	_wait(30)
	assert_eq(ruin.chamber.state, ChamberData.State.JAMMED)
	assert_true(_freed[0].is_jammed)
	assert_eq(ruin.chamber.half, MechanismData.COLUMN_REACH)
	assert_eq(_struck.size(), 0)


## Un paso atascado o abierto siempre deja llegar de una puerta a la otra.
func test_once_freed_you_can_walk_through() -> void:
	for by_column: bool in [true, false]:
		var ruin := _close(4)
		if by_column:
			_use_it(ruin.chamber.column())
		else:
			_wait(20)
			_pull(ruin, true)
		_wait(20)
		var chamber := ruin.chamber
		for step in range(-7, 8):
			for side: float in [-0.5, 0.5]:
				assert_true(ruin.is_floor(chamber.center + chamber.along * step * 0.5 + chamber.across * side))


func test_they_crush_anyone_and_reset() -> void:
	var ruin := _close(5)
	_actors.get_actor(_other).position = ruin.chamber.center
	_wait(60)
	assert_eq(_struck.size(), 2)
	assert_eq(GetHealthHandler.new(_health).handle(_other), 0)
	assert_eq(GetHealthHandler.new(_health).handle(_me), 1, "al explorador no lo tumba")
	assert_true(_left[0].was_thrown_out)
	assert_eq(ruin.chamber.state, ChamberData.State.WAITING, "se puede volver a intentar")
	assert_eq(ruin.chamber.half, ruin.chamber.half_wide)
	for cell in ruin.chamber.doors:
		assert_true(ruin.map.is_walkable(cell))


## Sin saber nada: mirar un rato largo, y rengo ir a las tres palancas en el peor orden.
func test_there_is_always_time_to_try_every_lever() -> void:
	for ruin_seed in SEEDS:
		_struck.clear()
		var ruin := _close(ruin_seed)
		var chamber := ruin.chamber
		_wait(5)
		var levers := chamber.mechanisms.filter(func(one: MechanismData) -> bool: return not one.is_column())
		levers.sort_custom(func(one: MechanismData, other: MechanismData) -> bool: return not one.is_right and other.is_right)
		var from := chamber.center
		for lever: MechanismData in levers:
			_wait(from.distance_to(lever.position) / (4 * GetPaceHandler.LAME) + 1)
			assert_eq(chamber.state, ChamberData.State.CLOSING, "ruina %d" % ruin_seed)
			_use_it(lever)
			assert_true(lever.is_used, "ruina %d: la taparon antes" % ruin_seed)
			from = lever.position
		assert_eq(chamber.state, ChamberData.State.OPENING, "ruina %d" % ruin_seed)
		assert_eq(_struck.size(), 0)


func test_the_three_signs_are_different() -> void:
	for ruin_seed in SEEDS:
		var words: Dictionary[WordType, bool] = {}
		for mechanism in _dig(ruin_seed).chamber.mechanisms:
			words[mechanism.word] = true
		assert_eq(words.size(), 4, "tres palabras y la columna")


func test_no_rocks_while_they_close() -> void:
	var ruin := _close(1)
	ruin.awake = 3
	ruin.rolls_in = 1
	var traps: Array[TrapSetEvent] = []
	EventBus.subscribe(TrapSetEvent, func(event: TrapSetEvent) -> void: traps.append(event))
	var walk := RunRuinsHandler.new(_ruins, GetPositionHandler.new(_actors))
	for i in 50:
		walk.handle(0.1)
	assert_eq(traps.size(), 0)


func _dig(ruin_seed: int) -> RuinData:
	var map := MapData.new(60)
	map.start = Vector2(ruin_seed, 1)
	map.things = [ThingPlacement.new(_type.door, Vector2(20, 20))]
	DigRuinsHandler.new(_ruins).handle(map, [_type])
	_ruins.ruins[0].inside = [_me]
	return _ruins.ruins[0]


func _close(ruin_seed: int) -> RuinData:
	var ruin := _dig(ruin_seed)
	_stand(ruin.chamber.center)
	_run.handle(0.01)
	return ruin


func _stand(place: Vector2) -> void:
	_actors.get_actor(_me).position = place


func _wait(seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		_run.handle(0.05)


func _pull(ruin: RuinData, right: bool) -> void:
	for mechanism in ruin.chamber.mechanisms:
		if not mechanism.is_column() and mechanism.is_right == right:
			_use_it(mechanism)
			return


func _use_it(mechanism: MechanismData) -> void:
	if _offer.handle(mechanism.position).any(func(one: TargetData) -> bool: return one.id == mechanism.id):
		_use.handle(TargetUsedEvent.new(_me, TargetData.new(OfferMechanismsHandler.KIND, mechanism.id, mechanism.position)))
