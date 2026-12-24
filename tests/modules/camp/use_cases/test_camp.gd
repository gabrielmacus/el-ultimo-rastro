extends GutTest
## Los módulos juntos, como en el juego: acampar toca recursos, energía, día y cartas.

var _me: int
var _wood: ResourceType
var _camp: CampType
var _spear: RecipeType


func before_each() -> void:
	EventBus.clear()
	ActorsModule.register()
	TargetsModule.register()
	EnergyModule.register()
	DayModule.register()
	GatheringModule.register()
	CampModule.register()
	CardsModule.register()
	_wood = ResourceType.new()
	_camp = CampType.new()
	_camp.fire_cost = {_wood: 2}
	_camp.pitch_minutes = 0
	_spear = RecipeType.new()
	_spear.card = CardType.new()
	_spear.card.uses = 4
	_spear.ingredients = {_wood: 2}


func after_all() -> void:
	EventBus.clear()


func test_the_fire_costs_wood_and_gives_a_full_rest() -> void:
	_wait_for_dusk()
	_join({_wood: 3})
	_tire(100)

	assert_true(_pitch())
	assert_eq(GatheringModule.count_resource.handle(_wood), 1)
	CampModule.sleep.handle()

	assert_eq(EnergyModule.get_energy.handle(_me), 100)
	assert_eq(DayModule.get_day.handle().number(), 2)
	assert_false(CampModule.is_camping.handle())


func test_without_wood_you_can_still_sleep_but_recover_half() -> void:
	_wait_for_dusk()
	_join({_wood: 1})
	_tire(100)

	assert_true(_pitch())
	CampModule.sleep.handle()

	assert_eq(GatheringModule.count_resource.handle(_wood), 1)
	assert_eq(EnergyModule.get_energy.handle(_me), 50)


func test_food_is_cooked_only_with_a_fire_and_heals() -> void:
	HealthModule.register()
	var meat := ResourceType.new()
	meat.health_when_cooked = 3
	meat.energy_when_used = 25
	_join({_wood: 2, meat: 2})
	_tire(50)
	EventBus.publish(ActorHurtEvent.new(_me, 10))
	CampModule.cook.handle(_me, meat)
	assert_eq(GatheringModule.count_resource.handle(meat), 2, "hace falta el campamento")

	_pitch()
	CampModule.cook.handle(_me, meat)

	assert_eq(GatheringModule.count_resource.handle(meat), 1)
	assert_eq(HealthModule.get_health.handle(_me), HealthModule.EXPLORER_HEALTH - 7)
	assert_eq(EnergyModule.get_energy.handle(_me), 75)


func test_the_place_has_to_be_clear() -> void:
	_join({_wood: 2})
	var tree := ResourceSourceType.new()
	tree.resource = _wood
	GatheringModule.add_source.handle(tree, Vector2(1, 0))

	assert_false(_pitch())
	assert_eq(GatheringModule.count_resource.handle(_wood), 2)


func test_sleeping_needs_a_camp() -> void:
	_wait_for_dusk()
	_join({})

	CampModule.sleep.handle()

	assert_eq(DayModule.get_day.handle().number(), 1)


func test_you_cannot_sleep_the_day_away() -> void:
	_join({_wood: 2})
	_tire(100)
	assert_true(_pitch())

	CampModule.sleep.handle()

	assert_true(CampModule.is_camping.handle())
	assert_eq(EnergyModule.get_energy.handle(_me), 0)


func test_leaving_without_sleeping_recovers_nothing() -> void:
	_join({})
	_tire(30)
	_pitch()

	CampModule.leave_camp.handle()

	assert_eq(EnergyModule.get_energy.handle(_me), 70)
	assert_eq(DayModule.get_day.handle().number(), 1)


func test_the_camp_stays_and_going_back_is_free() -> void:
	_join({_wood: 5})
	_pitch()
	CampModule.leave_camp.handle()
	assert_false(CampModule.is_camping.handle())

	CampModule.enter_camp.handle(Vector2(20, 20))
	assert_false(CampModule.is_camping.handle(), "está lejos")
	CampModule.enter_camp.handle(Vector2(1, 1))

	assert_true(CampModule.is_camping.handle())
	assert_true(CampModule.get_camp.handle().has_fire)
	assert_eq(GatheringModule.count_resource.handle(_wood), 3)


func test_pitching_somewhere_else_moves_the_camp() -> void:
	_join({_wood: 5})
	_pitch()
	CampModule.leave_camp.handle()

	CampModule.pitch_camp.handle(_me, Vector2(20, 20), _camp)

	assert_eq(GatheringModule.count_resource.handle(_wood), 1)
	assert_true(CampModule.is_near_camp.handle(Vector2(20, 20)))
	assert_false(CampModule.is_near_camp.handle(Vector2.ZERO))


func test_pitching_takes_time_but_going_back_does_not() -> void:
	_camp.pitch_minutes = 90
	_join({_wood: 2})
	_pitch()
	assert_eq(DayModule.get_day.handle().minutes, 90.0)

	CampModule.leave_camp.handle()
	CampModule.enter_camp.handle(Vector2.ZERO)

	assert_eq(DayModule.get_day.handle().minutes, 90.0)


func test_the_fire_lasts_until_dawn() -> void:
	_wait_for_dusk()
	_join({_wood: 5})
	_pitch()
	CampModule.sleep.handle()
	assert_false(CampModule.get_camp.handle().has_fire, "se apagó al amanecer")

	CampModule.enter_camp.handle(Vector2.ZERO)
	CampModule.light_fire.handle()

	assert_true(CampModule.get_camp.handle().has_fire)
	assert_eq(GatheringModule.count_resource.handle(_wood), 1)


func test_the_fire_also_goes_out_after_a_night_awake() -> void:
	_join({_wood: 2})
	_pitch()

	DayModule.advance_day.handle(DayData.MINUTES_PER_DAY)

	assert_false(CampModule.get_camp.handle().has_fire)


func test_pitching_through_dawn_leaves_the_fire_lit() -> void:
	_camp.pitch_minutes = 90
	DayModule.advance_day.handle(DayData.MINUTES_PER_DAY - 30)
	_join({_wood: 2})

	_pitch()

	assert_true(CampModule.get_camp.handle().has_fire)


func test_the_fire_can_be_lit_later() -> void:
	_join({_wood: 1})
	_pitch()
	CampModule.light_fire.handle()
	assert_false(CampModule.get_camp.handle().has_fire)

	EventBus.publish(ExplorerJoinedEvent.new(99, _kit({_wood: 3})))
	CampModule.light_fire.handle()
	CampModule.light_fire.handle()

	assert_true(CampModule.get_camp.handle().has_fire)
	assert_eq(GatheringModule.count_resource.handle(_wood), 2, "se paga una sola vez")


func test_resting_trades_an_hour_for_some_energy() -> void:
	_join({_wood: 2})
	_tire(100)
	CampModule.rest.handle()
	assert_eq(EnergyModule.get_energy.handle(_me), 0, "solo se descansa en el campamento")
	_pitch()

	CampModule.rest.handle()

	assert_eq(EnergyModule.get_energy.handle(_me), 10)
	assert_eq(DayModule.get_day.handle().minutes, 60.0)


func test_resting_without_fire_recovers_less() -> void:
	_join({})
	_tire(100)
	_pitch()

	CampModule.rest.handle()

	assert_eq(EnergyModule.get_energy.handle(_me), 5)


func test_crafting_uses_the_recipe_and_gives_a_new_card() -> void:
	_join({_wood: 5})
	CardsModule.craft_card.handle(_me, _spear)
	assert_eq(CardsModule.get_cards.handle(_me).size(), 0, "solo se fabrica en el campamento")
	_pitch()

	CardsModule.craft_card.handle(_me, _spear)
	CardsModule.craft_card.handle(_me, _spear)

	var cards := CardsModule.get_cards.handle(_me)
	assert_eq(cards.size(), 1, "la madera alcanza para una")
	assert_eq(cards[0].uses_left, 4)
	assert_eq(GatheringModule.count_resource.handle(_wood), 1)


func test_one_tool_gives_several_cards_that_wear_together() -> void:
	var machete := _tool()
	_join({_wood: 5}, [machete])
	var cards := CardsModule.get_cards.handle(_me)
	assert_eq(cards.size(), 3)

	var worn_out: Array[CardWornOutEvent] = []
	EventBus.subscribe(CardWornOutEvent, func(event: CardWornOutEvent) -> void: worn_out.append(event))
	var worn_blows := 0
	for card: CardData in cards.duplicate():
		var played := CardPlayedEvent.new(_me, card, false)
		worn_blows += int(played.was_worn)
		EventBus.publish(played)
	EventBus.publish(CardPlayedEvent.new(_me, cards[0], false))
	assert_eq(worn_out.size(), 1, "avisa una sola vez, cuando se gasta")
	assert_eq(worn_blows, 3 - machete.uses, "el último golpe con filo todavía es con filo")
	assert_true(cards[0].needs_repair())

	assert_eq(cards.size(), 3, "gastada no se pierde")
	assert_eq(cards[0].uses_left, 0)
	assert_eq(cards[2].damage(), 2, "pega la mitad")


func test_a_tool_is_repaired_in_the_camp() -> void:
	_join({_wood: 4}, [_tool()])
	var cards := CardsModule.get_cards.handle(_me)
	EventBus.publish(CardPlayedEvent.new(_me, cards[0], false))
	CardsModule.repair_card.handle(_me, cards[1])
	assert_eq(cards[0].uses_left, 1, "solo en el campamento")
	_pitch()

	CardsModule.repair_card.handle(_me, cards[1])
	CardsModule.repair_card.handle(_me, cards[1])

	assert_eq(cards[0].uses_left, 2)
	assert_eq(GatheringModule.count_resource.handle(_wood), 1, "la fogata y un solo arreglo")


func _tool() -> CardType:
	var type := CardType.new()
	type.uses = 2
	type.copies = 3
	type.damage = 5
	type.repair_cost = {_wood: 1}
	return type


func test_starting_cards_are_like_any_other() -> void:
	_join({}, [_spear.card])

	var cards := CardsModule.get_cards.handle(_me)
	assert_eq(cards[0].type, _spear.card)
	assert_eq(cards[0].uses_left, 4)


func _join(resources: Dictionary[ResourceType, int], cards: Array[CardType] = []) -> void:
	_me = ActorsModule.add_explorer.handle(Vector2.ZERO, 4, _kit(resources, cards))


func _kit(resources: Dictionary[ResourceType, int], cards: Array[CardType] = []) -> StartingKit:
	var kit := StartingKit.new()
	kit.resources = resources
	kit.cards = cards
	return kit


func _tire(energy: int) -> void:
	EventBus.publish(ResourceGatheredEvent.new(_me, 0, _wood, 0, 0, energy, 0))


func _wait_for_dusk() -> void:
	DayModule.advance_day.handle(DayPhase.DUSK_START)


func _pitch() -> bool:
	CampModule.pitch_camp.handle(_me, Vector2.ZERO, _camp)
	return CampModule.is_camping.handle()
