extends GutTest
## Lo que enseñan las tribus: se aprende una vez, no se pierde, y cambia lo que se puede hacer.

const ME := 1

var _learned: Array[LoreLearnedEvent] = []


func before_each() -> void:
	EventBus.clear()
	_learned.clear()
	LoreModule.register()
	EventBus.subscribe(LoreLearnedEvent, func(event: LoreLearnedEvent) -> void: _learned.append(event))


func after_all() -> void:
	EventBus.clear()


func test_it_is_learned_once_and_only_by_who_was_there() -> void:
	assert_false(LoreModule.knows.handle(ME, Lore.Kind.TRAIL))
	_teach(Lore.Kind.TRAIL)
	_teach(Lore.Kind.TRAIL)
	assert_true(LoreModule.knows.handle(ME, Lore.Kind.TRAIL))
	assert_false(LoreModule.knows.handle(ME, Lore.Kind.PLANTS))
	assert_false(LoreModule.knows.handle(ME + 1, Lore.Kind.TRAIL))
	assert_eq(_learned.size(), 1)


func test_a_new_map_does_not_take_it_away() -> void:
	_teach(Lore.Kind.PLANTS)
	EventBus.publish(MapGeneratedEvent.new(MapData.new(10)))
	assert_true(LoreModule.knows.handle(ME, Lore.Kind.PLANTS))


func test_the_remedy_is_prepared_with_fire_and_only_knowing_how() -> void:
	ActorsModule.register()
	TargetsModule.register()
	EnergyModule.register()
	DayModule.register()
	GatheringModule.register()
	CampModule.register()
	EventBus.publish(ExplorerJoinedEvent.new(ME, StartingKit.new()))
	var brew: BrewType = load("res://modules/camp/definitions/brews/remedy.tres")
	var kit: Dictionary[ResourceType, int] = {}
	for herb in brew.ingredients:
		kit[herb] = brew.ingredients[herb]
	GatheringModule._bring_resources.handle(kit)
	CampModule.get_camp.handle().is_inside = true
	CampModule.get_camp.handle().has_fire = true
	CampModule.brew.handle(ME, brew)
	assert_eq(GatheringModule.count_resource.handle(brew.gives), 0, "todavía no sabe")
	_teach(Lore.Kind.PLANTS)
	CampModule.brew.handle(ME, brew)
	assert_eq(GatheringModule.count_resource.handle(brew.gives), 1)
	assert_false(GatheringModule.has_resources.handle(kit), "las hierbas se gastaron")


func test_each_tribe_that_has_something_to_teach_teaches_it_in_its_village() -> void:
	var taught: Dictionary[String, Lore.Kind] = {"odrakai": Lore.Kind.PLANTS, "varkai": Lore.Kind.TRAIL}
	for tribe in taught:
		var village: PlaceType = load("res://modules/places/definitions/%s_village.tres" % tribe)
		assert_true(village.options.any(func(option: PlaceOption) -> bool:
			return option.outcomes.any(func(outcome: PlaceOutcome) -> bool: return outcome.lore == taught[tribe])), tribe)


func _teach(lore: Lore.Kind) -> void:
	var outcome := PlaceOutcome.new()
	outcome.lore = lore
	EventBus.publish(OptionChosenEvent.new(ME, null, PlaceOption.new(), outcome))
