extends GutTest
## Las historias, con los módulos juntos.

var _me: int
var _type: StoryType
var _appeared: Array[StoryPersonAppearedEvent] = []
var _way := PackedVector2Array([Vector2(1, 1), Vector2(11, 1), Vector2(21, 1), Vector2(31, 1)])


func before_each() -> void:
	EventBus.clear()
	_appeared.clear()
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
	TribesModule.register()
	PlacesModule.register()
	JourneyModule.register()
	StoriesModule.register()
	EventBus.subscribe(StoryPersonAppearedEvent,
		func(event: StoryPersonAppearedEvent) -> void: _appeared.append(event))
	_me = ActorsModule.add_explorer.handle(Vector2.ZERO, 4, StartingKit.new())
	_type = StoryType.new()
	_type.steps = [
		_step(&"start", 0, [&"later", &"end", &"here", &""]), _step(&"later", 1, [&"end"]), _step(&"here", 0, [&"end"]),
		_step(&"end", 0, [])]
	_arrive()


func after_all() -> void:
	EventBus.clear()


func test_someone_waits_beside_the_way() -> void:
	assert_eq(_appeared.size(), 1)
	assert_almost_eq(_appeared[0].position.y, 1.0, 2.0)
	assert_eq(StoriesModule.get_stories.handle().size(), 0, "todavía no te enteraste")


func test_what_you_choose_decides_the_next_step_and_it_comes_zones_later() -> void:
	_choose(0)
	assert_eq(_story().step.id, &"later")
	assert_eq(_story().notes, ["nota later"] as Array[String])
	assert_eq(_appeared.size(), 1, "en esta zona no")

	_next_zone()

	assert_eq(_appeared.size(), 2)
	_choose(0)
	assert_true(_story().is_over)


func test_other_choice_other_ending() -> void:
	_choose(1)
	assert_true(_story().is_over)
	_next_zone()
	assert_eq(_appeared.size(), 1)


func test_a_step_can_go_on_in_the_same_zone() -> void:
	_choose(2)
	assert_eq(_appeared.size(), 2)
	assert_gt(_appeared[1].position.x, _appeared[0].position.x, "más adelante")


func test_without_a_next_step_it_is_over() -> void:
	_choose(3)
	_next_zone()
	assert_eq(_appeared.size(), 1)


func test_if_you_pass_by_they_wait_in_the_next_zone() -> void:
	_next_zone()
	assert_eq(_appeared.size(), 2)
	_choose(0)
	assert_eq(_story().step.id, &"later")


func test_who_got_tired_of_waiting_goes_on_without_you() -> void:
	_type.steps[1].waits_zones = 2
	_type.steps[1].if_late = &"here"
	_choose(0)
	_next_zone()
	_next_zone()
	assert_eq(_story().step.id, &"later", "todavía espera")

	_next_zone()

	assert_eq(_story().step.id, &"here")
	assert_eq(_story().notes[-1], "nota here")
	assert_eq(_appeared.size(), 4, "te sale al encuentro en esa misma zona")


func test_the_stories_of_the_game_are_well_written() -> void:
	for path in DirAccess.get_files_at("res://modules/stories/definitions"):
		if not path.ends_with(".tres"):
			continue
		var story: StoryType = load("res://modules/stories/definitions/" + path)
		var reached: Dictionary[StringName, bool] = {story.steps[0].id: true}
		for step in story.steps:
			if step.scene == null:
				continue
			if step.waits_zones > 0:
				reached[step.if_late] = true
				assert_not_null(story.find(step.if_late), "%s, %s: falta qué pasa si no llega" % [path, step.id])
			assert_not_null(step.scene.person, "%s, %s: falta quién" % [path, step.id])
			for option in step.scene.options:
				for outcome in option.outcomes:
					reached[outcome.next_step] = true
					assert_true(outcome.next_step == &"" or story.find(outcome.next_step) != null,
						"%s: no existe el paso %s" % [path, outcome.next_step])
		for step in story.steps:
			assert_true(reached.has(step.id), "%s: nada lleva al paso %s" % [path, step.id])
			assert_true(step == story.steps[0] or step.note != "", "%s: falta la nota de %s" % [path, step.id])



func test_nobody_waits_in_the_water() -> void:
	var map := MapData.new(40)
	for x in 40:
		for y: int in [2, 3]:
			map.set_terrain(Vector2i(x, y), Terrain.Kind.WATER)
	EventBus.publish(MapGeneratedEvent.new(map))
	_appeared.clear()
	var types: Array[StoryType] = [_type]
	StoriesModule.show_people.start(types, _way)
	assert_eq(_appeared.size(), 1)
	assert_true(map.is_walkable(Vector2i(_appeared[0].position.floor())), str(_appeared[0].position))


func _arrive() -> void:
	EventBus.publish(MapGeneratedEvent.new(MapData.new(40)))
	var types: Array[StoryType] = [_type]
	StoriesModule.show_people.start(types, _way)


func _next_zone() -> void:
	var outcome := PlaceOutcome.new()
	outcome.opens_way = true
	EventBus.publish(PlaceLeftEvent.new(_me, PlaceData.new(999, PlaceType.new(), Vector2.ZERO), outcome))
	_arrive()


func _choose(index: int) -> void:
	PlacesModule.enter_place.handle(_me, _appeared[-1].place_id)
	PlacesModule.choose_option.handle(_story_in(index))
	PlacesModule.leave_place.handle()


func _story_in(index: int) -> PlaceOption:
	return StoriesModule.show_people._stories.stories[0].step.scene.options[index]


func _story() -> StoryData:
	return StoriesModule.show_people._stories.stories[0]


func _step(id: StringName, zones_later: int, leads_to: Array[StringName]) -> StoryStep:
	var step := StoryStep.new()
	step.id = id
	step.note = "nota %s" % id
	step.zones_later = zones_later
	if leads_to.is_empty():
		return step
	step.scene = PlaceType.new()
	step.scene.person = PersonType.new()
	step.scene.person.tribe = TribeType.new()
	for next in leads_to:
		var option := PlaceOption.new()
		var outcome := PlaceOutcome.new()
		outcome.next_step = next
		option.outcomes = [outcome]
		step.scene.options.append(option)
	return step
