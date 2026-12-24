extends GutTest
## Cada tribu tiene su aldea, y se acuerdan de lo que hizo el explorador. Con las fichas de verdad.

const TRIBES := "res://modules/tribes/definitions/%s.tres"

var _me: int
var _tribe: TribeType


func before_each() -> void:
	EventBus.clear()
	for module: String in ["Actors", "Targets", "World", "Energy", "Day", "Gathering", "Camp", "Cards", "Health", "Animals", "Encounters", "Infection",
			"Backpack", "Hazards", "Ruins", "Tribes", "Clues", "Places"]:
		(load("res://modules/%s/%s_module.gd" % [module.to_lower(), module.to_lower()]) as Script).call("register")
	_me = ActorsModule.add_explorer.handle(Vector2.ZERO, 4, StartingKit.new())


func after_all() -> void:
	EventBus.clear()


func test_no_two_villages_offer_the_same() -> void:
	var texts: Array[String] = []
	for name: String in ["tender", "burner", "hidden"]:
		var village := (load(TRIBES % name) as TribeType).village
		assert_true(village.is_lived_in)
		for option in village.options:
			assert_does_not_have(texts, option.text)
			texts.append(option.text)
			for text: String in [option.text] + option.outcomes.map(func(outcome: PlaceOutcome) -> String: return outcome.text):
				assert_false(StoryText.read(text).begins_with("@"), text)
		var remembered: Array = village.options.reduce(func(all: Array, option: PlaceOption) -> Array:
			return all + option.outcomes.map(func(outcome: PlaceOutcome) -> StringName: return outcome.remember), [])
		for what in village.again:
			assert_has(remembered, what, "nadie lo puede recordar si no pasa")
			assert_false(StoryText.read(village.again[what]).begins_with("@"), what)
		for option in village.options:
			for what: StringName in [option.after, option.unless]:
				assert_true(what == &"" or what in remembered, "%s: %s" % [option.text, what])


func test_the_second_visit_is_not_like_the_first() -> void:
	var place := _arrive("hidden")
	assert_false(PlacesModule.remembers.shows_people(_tribe.village), "se esconden")
	assert_eq(_offered(), ["@varkai_leave", "@varkai_huts"])
	var before := PlacesModule.remembers.text_of(_tribe.village)

	_choose("@varkai_leave")
	PlacesModule.leave_place.handle()
	PlacesModule.enter_place.handle(_me, place)

	assert_true(PlacesModule.remembers.shows_people(_tribe.village), "salieron")
	assert_ne(PlacesModule.remembers.text_of(_tribe.village), before)
	assert_eq(_offered(), ["@varkai_eat", "@varkai_learn", "@varkai_huts"])


func test_they_still_remember_in_another_zone() -> void:
	_arrive("tender")
	_choose("@odrakai_sit")
	PlacesModule.leave_place.handle()
	EventBus.publish(MapGeneratedEvent.new(MapData.new(10)))

	_arrive("tender")
	assert_does_not_have(_offered(), "@odrakai_sit")
	assert_has(_offered(), "@odrakai_cover")
	assert_has(_offered(), "@odrakai_water", "eso se puede hacer en cada aldea")


func test_each_thing_is_done_once_in_each_village() -> void:
	var place := _arrive("tender")
	_choose("@odrakai_water")
	assert_eq(_count("healing_herb"), 5)
	PlacesModule.leave_place.handle()
	PlacesModule.enter_place.handle(_me, place)
	_choose("@odrakai_water")
	assert_eq(_count("healing_herb"), 5)


func _arrive(name: String) -> int:
	_tribe = load(TRIBES % name) as TribeType
	TribesModule.get_host._tribes.owner = _tribe
	var bag: Dictionary[ResourceType, int] = {}
	for item: String in ["fruit", "fiber", "water", "poison_herb", "healing_herb"]:
		bag[_item(item)] = 3 - _count(item)
	GatheringModule._bring_resources.handle(bag)
	var place := PlacesModule.add_place.handle(_tribe.village, Vector2.ONE)
	PlacesModule.enter_place.handle(_me, place)
	return place


func _offered() -> Array:
	return _tribe.village.options.filter(PlacesModule.can_choose.is_offered).map(func(option: PlaceOption) -> String: return option.text)


func _choose(text: String) -> void:
	PlacesModule.choose_option.handle(_tribe.village.options.filter(func(option: PlaceOption) -> bool: return option.text == text)[0])


func _item(name: String) -> ResourceType:
	return load("res://modules/gathering/definitions/resources/%s.tres" % name)


func _count(name: String) -> int:
	return GatheringModule.count_resource.handle(_item(name))
