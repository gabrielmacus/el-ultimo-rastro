extends GutTest
## Lo que las tribus recuerdan, con los módulos juntos.

var _me: int
var _owner: TribeType
var _visitor: TribeType
var _place: PlaceType
var _changes: Array[OpinionChangedEvent] = []


func before_each() -> void:
	EventBus.clear()
	_changes.clear()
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
	RuinsModule.register()
	PlacesModule.register()
	EventBus.subscribe(OpinionChangedEvent, func(event: OpinionChangedEvent) -> void: _changes.append(event))
	var map := MapData.new(40)
	map.start = Vector2(20, 20)
	EventBus.publish(MapGeneratedEvent.new(map))
	_me = ActorsModule.add_explorer.handle(map.start, 4, StartingKit.new())
	var types: Array[TribeType] = [_tribe(&"north", [&"south"]), _tribe(&"south", [&"north"])]
	TribesModule.settle_tribes.handle(map, types, ThingKind.new())
	_owner = TribesModule.get_host.handle(null)
	_visitor = types[1] if _owner == types[0] else types[0]
	_place = PlaceType.new()
	EventBus.publish(PlaceEnteredEvent.new(_me, PlaceData.new(1, _place, map.start)))


func after_all() -> void:
	EventBus.clear()


func test_nobody_thinks_anything_at_first() -> void:
	assert_eq(_changes.size(), 0)
	assert_eq(_attitude(_owner), Attitude.Kind.NEUTRAL)


func test_trading_earns_trust_and_a_refusal_does_not() -> void:
	EventBus.publish(ItemOfferedEvent.new(_me, TradeType.new(), TradeAnswer.Kind.REFUSED))
	assert_eq(_changes.size(), 0)

	EventBus.publish(ItemOfferedEvent.new(_me, TradeType.new(), TradeAnswer.Kind.ACCEPTED))
	EventBus.publish(ItemOfferedEvent.new(_me, TradeType.new(), TradeAnswer.Kind.ACCEPTED))

	assert_eq(_attitude(_owner), Attitude.Kind.FRIENDLY)
	assert_eq(_attitude(_visitor), Attitude.Kind.NEUTRAL, "cada tribu recuerda lo suyo")


func test_robbing_them_turns_all_their_people_against_you() -> void:
	var map_people := AnimalsModule._ambush._animals

	_choose(-3)

	assert_eq(_attitude(_owner), Attitude.Kind.HOSTILE)
	assert_eq(_changes[0].deed, Deed.Kind.WRONGED)
	for id in map_people.ids():
		var man := map_people.get_animal(id)
		assert_eq(man.would_fight_explorers(), man.type == _owner.fighter)


func test_a_hostile_tribe_can_be_won_back() -> void:
	_choose(-3)
	_choose(2)
	assert_eq(_attitude(_owner), Attitude.Kind.NEUTRAL)


func test_what_nobody_saw_does_not_count() -> void:
	for tribe: TribeType in [_owner, _visitor]:
		_move_people(tribe, Vector2(39, 39))
	EventBus.publish(AnimalFellEvent.new(_me, 99, _owner.fighter))
	assert_eq(_changes.size(), 0)


func test_taking_what_one_of_them_dropped_in_front_of_them_is_stealing() -> void:
	var gathered := ResourceGatheredEvent.new(_me, 1, null, 1, 1, 0, 5, _owner.fighter.side)
	_move_people(_owner, Vector2(39, 39))
	EventBus.publish(gathered)
	assert_eq(_trust(_owner), 0, "nadie lo vio")

	_move_people(_owner, Vector2(22, 20))
	EventBus.publish(gathered)

	assert_eq(_trust(_owner), -1)


func test_beating_one_angers_them_and_pleases_their_enemies() -> void:
	_move_people(_visitor, Vector2(22, 20))
	EventBus.publish(AnimalFellEvent.new(_me, 99, _owner.fighter))
	assert_eq(_trust(_owner), -1)
	assert_eq(_trust(_visitor), 1)

	EventBus.publish(AnimalFellEvent.new(_me, 98, _owner.fighter, AnimalType.new()))
	assert_eq(_trust(_owner), -1, "si lo tumbó otro, no fuiste vos")


func test_beating_who_attacked_one_of_them_earns_trust() -> void:
	var beast := AnimalType.new()
	beast.moves = [AnimalMove.new()]
	var man := TribesModule._populate._tribes.of(_owner)[0]
	var saved: Array[int] = [man]
	EventBus.publish(ExplorerCaughtEvent.new(_me, {90: beast}, saved))
	var encounter := EncounterData.new(_me, [], [], RandomNumberGenerator.new())
	AnimalsModule._ambush._animals.add(90, AnimalData.new(beast))

	EventBus.publish(EncounterEndedEvent.new(encounter, EncounterResult.Kind.WON))

	assert_eq(_trust(_owner), 2)
	assert_eq(_changes[0].deed, Deed.Kind.SAVED)


func test_they_remember_how_you_treated_the_one_that_fought_beside_you() -> void:
	_fight_beside(EncounterResult.Kind.WON)
	assert_eq(_trust(_owner), 1)
	_fight_beside(EncounterResult.Kind.FLED)
	assert_eq(_trust(_owner), -1, "lo dejaste solo")


func test_if_he_falls_helping_you_and_you_win_they_value_it() -> void:
	EventBus.publish(ExplorerCaughtEvent.new(_me, {90: _beast()}))
	EventBus.publish(AllyFellEvent.new(_me, TribesModule._populate._tribes.of(_owner)[0], _owner.fighter))
	EventBus.publish(EncounterEndedEvent.new(
		EncounterData.new(_me, [], [], RandomNumberGenerator.new()), EncounterResult.Kind.WON))
	assert_eq(_trust(_owner), 1)
	assert_eq(_changes[-1].deed, Deed.Kind.FELL_BESIDE)


func test_what_they_remember_goes_with_you_to_the_next_zone() -> void:
	_choose(-3)
	var map := MapData.new(40)
	map.start = Vector2(20, 20)
	var types: Array[TribeType] = [_owner, _visitor]
	TribesModule.settle_tribes.handle(map, types, ThingKind.new())
	assert_eq(_trust(types[0]), -3)


func test_some_options_need_a_welcome() -> void:
	var option := PlaceOption.new()
	option.least = Attitude.Kind.NEUTRAL
	option.outcomes = [PlaceOutcome.new()]
	_place.options = [option]
	PlacesModule.enter_place.handle(_me, PlacesModule.add_place.handle(_place, Vector2(20, 20)))
	assert_true(PlacesModule.can_choose.handle(option))

	_choose(-3)

	assert_false(PlacesModule.can_choose.handle(option))


func test_what_happens_alone_with_one_is_known_by_the_rest_only_if_he_tells() -> void:
	var man := _alone_with_one()
	_choose(-3)
	assert_eq(_trust(_owner), 0, "nadie más lo vio")
	assert_eq(TribesModule.get_attitude.of_person(man, _me), Attitude.Kind.HOSTILE, "él sí lo sabe")

	EventBus.publish(DayStartedEvent.new())

	assert_eq(_trust(_owner), -3)


func test_who_is_gone_tells_nothing() -> void:
	var man := _alone_with_one()
	_choose(-3)
	EventBus.publish(AnimalLeftEvent.new(man))
	EventBus.publish(ZoneReachedEvent.new(2))
	assert_eq(_trust(_owner), 0)


func test_if_another_one_saw_it_they_all_know() -> void:
	_alone_with_one()
	ActorsModule.place_actor.handle(TribesModule._populate._tribes.of(_owner)[1], Vector2(22, 20))
	_choose(-3)
	assert_eq(_trust(_owner), -3)


func test_helping_one_tribe_can_betray_another_when_they_find_out() -> void:
	_visitor.bond = Bond.Kind.TENDS
	_owner.bond = Bond.Kind.BURNS
	var outcome := PlaceOutcome.new()
	outcome.trust = 2
	outcome.upsets = {Bond.Kind.TENDS: 2}
	EventBus.publish(OptionChosenEvent.new(_me, PlaceData.new(1, _place, Vector2.ZERO), PlaceOption.new(), outcome))
	assert_eq(_trust(_owner), 2)
	assert_eq(_trust(_visitor), 0, "todavía no lo saben")
	EventBus.publish(ZoneReachedEvent.new(2))
	assert_eq(_trust(_visitor), -2)


func test_a_friend_is_not_robbed_and_only_kin_get_everything() -> void:
	var rob := PlaceOption.new()
	rob.most = Attitude.Kind.NEUTRAL
	var ask := PlaceOption.new()
	ask.least = Attitude.Kind.KIN
	PlacesModule.enter_place.handle(_me, PlacesModule.add_place.handle(_place, Vector2(20, 20)))
	assert_true(PlacesModule.can_choose.is_offered(rob))
	assert_false(PlacesModule.can_choose.is_offered(ask))
	_choose(4)
	assert_false(PlacesModule.can_choose.is_offered(rob))
	assert_true(PlacesModule.can_choose.is_offered(ask))


# Con uno de la aldea, y los demás lejos
func _alone_with_one() -> int:
	_move_people(_owner, Vector2(39, 39))
	var man := TribesModule._populate._tribes.of(_owner)[0]
	ActorsModule.place_actor.handle(man, Vector2(20, 20))
	_place = _owner.meeting
	EventBus.publish(PlaceEnteredEvent.new(_me, PlaceData.new(1, _place, Vector2(20, 20))))
	return man


func _move_people(tribe: TribeType, place: Vector2) -> void:
	for id in TribesModule._populate._tribes.of(tribe):
		ActorsModule.place_actor.handle(id, place)


func _choose(trust: int) -> void:
	var outcome := PlaceOutcome.new()
	outcome.trust = trust
	EventBus.publish(OptionChosenEvent.new(_me, PlaceData.new(1, _place, Vector2.ZERO), PlaceOption.new(), outcome))


func _attitude(tribe: TribeType) -> Attitude.Kind:
	return TribesModule.get_attitude.handle(tribe, _me)


func _trust(tribe: TribeType) -> int:
	return TribesModule.get_opinion.handle(tribe).trust


func _tribe(side: StringName, enemies: Array[StringName]) -> TribeType:
	var tribe := TribeType.new()
	tribe.fighter = AnimalType.new()
	tribe.fighter.side = side
	tribe.fighter.enemies = enemies
	tribe.meeting = PlaceType.new()
	return tribe


func _beast() -> AnimalType:
	var beast := AnimalType.new()
	beast.moves = [AnimalMove.new()]
	return beast


func _fight_beside(result: EncounterResult.Kind) -> void:
	var man := TribesModule._populate._tribes.of(_owner)[0]
	var encounter := EncounterData.new(
		_me, [], [], RandomNumberGenerator.new(), FoeData.new(man, _owner.fighter))
	EventBus.publish(EncounterEndedEvent.new(encounter, result))
