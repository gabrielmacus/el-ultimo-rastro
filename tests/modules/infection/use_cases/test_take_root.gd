extends GutTest
## Cada caída acerca a la última, y qué pasa después depende de la dificultad.

const ME := 1

var _spread: Array[InfectionSpreadEvent] = []
var _rooted: Array[RootedEvent] = []
var _infections: InfectionRepository
var _fall: TakeRootHandler
var _let_go: LetGoHandler
var _journey: JourneyData


func before_each() -> void:
	EventBus.clear()
	_spread.clear()
	_rooted.clear()
	EventBus.subscribe(InfectionSpreadEvent, func(event: InfectionSpreadEvent) -> void: _spread.append(event))
	EventBus.subscribe(RootedEvent, func(event: RootedEvent) -> void: _rooted.append(event))
	_infections = InfectionRepository.new()
	_infections.begin(ME, 2)
	_fall = TakeRootHandler.new(_infections)
	_journey = JourneyData.new()
	_let_go = LetGoHandler.new(_infections)
	EventBus.subscribe(ZoneRepeatedEvent, _let_go.handle)


func after_all() -> void:
	EventBus.clear()


func test_each_fall_raises_the_mark_and_the_one_after_the_last_roots_you() -> void:
	for i in 3:
		_fall.handle(ME)
	assert_eq(_infections.level_of(ME), InfectionRepository.MAXIMUM)
	assert_eq(_spread.size(), 3)
	assert_true(_rooted.is_empty(), "todavía no")
	_fall.handle(ME)
	assert_eq(_rooted.size(), 1)
	assert_true(_infections.is_rooted(ME))


func test_in_normal_the_zone_starts_again_and_the_next_fall_is_not_the_last() -> void:
	_take_root()
	_journey.zone = 2
	assert_true(RepeatZoneHandler.new(_journey).handle())
	assert_eq(_journey.zone, 2)
	assert_false(_infections.is_rooted(ME))
	assert_eq(_infections.level_of(ME), InfectionRepository.MAXIMUM - 1)
	_fall.handle(ME)
	assert_eq(_rooted.size(), 1)


func test_in_hard_there_is_no_way_back() -> void:
	_take_root()
	_journey.difficulty = load("res://modules/journey/definitions/difficulties/hard.tres")
	assert_false(RepeatZoneHandler.new(_journey).handle())
	assert_true(_infections.is_rooted(ME))


func _take_root() -> void:
	for i in 4:
		_fall.handle(ME)
