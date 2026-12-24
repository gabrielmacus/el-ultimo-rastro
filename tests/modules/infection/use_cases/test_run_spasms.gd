extends GutTest
## Los espasmos: solo con la infección avanzada, al caminar, y nunca donde lo puedan perder.

var _me: int
var _started := 0


func before_each() -> void:
	EventBus.clear()
	ActorsModule.register()
	TargetsModule.register()
	WorldModule.register()
	EnergyModule.register()
	DayModule.register()
	GatheringModule.register()
	CampModule.register()
	CardsModule.register()
	HealthModule.register()
	AnimalsModule.register()
	EncountersModule.register()
	InfectionModule.register()
	_started = 0
	EventBus.subscribe(SpasmEvent, func(event: SpasmEvent) -> void: _started += int(event.is_starting))


func after_all() -> void:
	EventBus.clear()


func test_they_come_only_when_it_is_advanced_and_more_often_as_it_grows() -> void:
	_join(2)
	_walk(300)
	assert_eq(_started, 0)
	_join(3)
	_walk(300)
	var few := _started
	assert_between(few, 3, 7)
	_started = 0
	_join(5)
	_walk(300)
	assert_gt(_started, few)


func test_it_stops_you_a_moment_and_lets_go() -> void:
	_join(5)
	while _started == 0:
		_walk(0.1)
	assert_eq(ActorsModule.get_pace.handle(_me), 0.0)
	_walk(RunSpasmsHandler.LASTS + 0.1)
	assert_eq(ActorsModule.get_pace.handle(_me), 1.0)


func test_never_inside_a_ruin_nor_with_someone_after_you() -> void:
	_join(5)
	EventBus.publish(RuinEnteredEvent.new(_me, null))
	_walk(200)
	assert_eq(_started, 0, "adentro de una ruina")
	EventBus.publish(RuinLeftEvent.new(_me, null, {}, [], false))
	var hunter := AnimalData.new(AnimalType.new())
	hunter.target = _me
	hunter.mood = Mood.Kind.CHASING
	AnimalsModule.is_hunted._animals.add(999, hunter)
	_walk(200)
	assert_eq(_started, 0, "lo persiguen")
	hunter.mood = Mood.Kind.ROAMING
	_walk(200)
	assert_gt(_started, 0)


func test_standing_still_does_not_count() -> void:
	_join(5)
	for i in 2000:
		InfectionModule.run_spasms.handle(_me, 0.1)
	assert_eq(_started, 0)


func _join(level: int) -> void:
	var kit := StartingKit.new()
	kit.infection = level
	_me = ActorsModule.add_explorer.handle(Vector2.ZERO, 4, kit)


func _walk(seconds: float) -> void:
	for i in ceili(seconds / 0.1):
		ActorsModule.move_actor.handle(_me, Vector2.RIGHT, false)
		InfectionModule.run_spasms.handle(_me, 0.1)
