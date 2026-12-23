extends GutTest

var _day: DayData
var _advance: AdvanceDayHandler


func before_each() -> void:
	EventBus.clear()
	_day = DayData.new()
	_advance = AdvanceDayHandler.new(_day)


func after_all() -> void:
	EventBus.clear()


func test_the_day_goes_through_its_parts() -> void:
	var phases: Array[DayPhase.Kind] = []
	for hour in 24:
		if phases.is_empty() or phases[-1] != _day.phase():
			phases.append(_day.phase())
		_advance.handle(60)

	assert_eq(phases, [
		DayPhase.Kind.MORNING, DayPhase.Kind.AFTERNOON, DayPhase.Kind.DUSK, DayPhase.Kind.NIGHT,
	] as Array[DayPhase.Kind])


func test_a_night_awake_ends_in_the_next_morning() -> void:
	_advance.handle(DayData.MINUTES_PER_DAY - 10)
	assert_eq(_day.number(), 1)

	_advance.handle(30)

	assert_eq(_day.number(), 2)
	assert_eq(_day.minutes_since_dawn(), 20.0)


func test_sleeping_jumps_to_the_next_dawn() -> void:
	_advance.handle(DayPhase.NIGHT_START)

	StartNextDayHandler.new(_day).handle()

	assert_eq(_day.number(), 2)
	assert_eq(_day.minutes_since_dawn(), 0.0)


func test_working_takes_what_the_source_says() -> void:
	DayModule.register()

	EventBus.publish(ResourceGatheredEvent.new(1, 1, ResourceType.new(), 1, 1, 0, 90))

	assert_eq(DayModule.get_day.handle().minutes, 90.0)
