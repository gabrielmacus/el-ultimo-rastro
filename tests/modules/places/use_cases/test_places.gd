extends GutTest
## Los lugares donde se elige, con los módulos juntos.

var _me: int
var _place_id: int
var _food: ResourceType
var _type: PlaceType
var _option: PlaceOption
var _outcome: PlaceOutcome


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
	TribesModule.register()
	PlacesModule.register()
	_food = ResourceType.new()
	_outcome = PlaceOutcome.new()
	_option = PlaceOption.new()
	_option.outcomes = [_outcome]
	_type = PlaceType.new()
	_type.options = [_option]
	var kit := StartingKit.new()
	kit.resources = {_food: 2}
	_me = ActorsModule.add_explorer.handle(Vector2.ZERO, 4, kit)
	_place_id = PlacesModule.add_place.handle(_type, Vector2(1, 0))


func after_all() -> void:
	EventBus.clear()


func test_an_option_costs_what_it_says_and_leaves_what_it_gives() -> void:
	var stone := ResourceType.new()
	_option.resources = {_food: 2}
	_option.energy = 20
	_option.minutes = 60
	_outcome.resources = {stone: 3}
	_outcome.cards = [CardType.new()]
	_outcome.health = -4
	_visit()

	PlacesModule.choose_option.handle(_option)

	assert_eq(GatheringModule.count_resource.handle(_food), 0)
	assert_eq(GatheringModule.count_resource.handle(stone), 3)
	assert_eq(EnergyModule.get_energy.handle(_me), 80)
	assert_eq(DayModule.get_day.handle().minutes, 60.0)
	assert_eq(CardsModule.get_cards.handle(_me).size(), 1)
	assert_eq(HealthModule.get_health.handle(_me), 16)


func test_what_you_cannot_pay_you_cannot_choose() -> void:
	_option.resources = {_food: 3}
	_visit()
	assert_false(PlacesModule.can_choose.handle(_option))

	PlacesModule.choose_option.handle(_option)

	assert_eq(GatheringModule.count_resource.handle(_food), 2)


func test_you_choose_once_but_may_leave_and_come_back() -> void:
	_outcome.resources = {_food: 1}
	_visit()
	PlacesModule.leave_place.handle()
	assert_not_null(PlacesModule.find_place.handle(_place_id), "sin elegir, sigue ahí")
	_visit()

	PlacesModule.choose_option.handle(_option)
	PlacesModule.choose_option.handle(_option)
	PlacesModule.leave_place.handle()

	assert_eq(GatheringModule.count_resource.handle(_food), 3)
	assert_null(PlacesModule.find_place.handle(_place_id))


func test_a_place_hurts_but_never_knocks_you_down() -> void:
	_outcome.health = -50
	_visit()

	PlacesModule.choose_option.handle(_option)

	assert_eq(HealthModule.get_health.handle(_me), 1)


func test_the_plant_gives_its_card_and_takes_its_price() -> void:
	_outcome.gift = CardType.new()
	_visit()

	PlacesModule.choose_option.handle(_option)

	assert_eq(InfectionModule.get_infection.handle(_me), 1)
	assert_eq(HealthModule.get_maximum.handle(_me), 18)
	assert_eq(CardsModule.get_cards.handle(_me).size(), 1)


func test_what_was_waiting_attacks_when_you_leave() -> void:
	_outcome.ambush = AnimalType.new()
	_outcome.ambush.moves = [AnimalMove.new()]
	_visit()
	PlacesModule.choose_option.handle(_option)
	assert_null(EncountersModule.get_encounter.handle(), "primero se lee lo que pasó")

	PlacesModule.leave_place.handle()

	assert_eq(EncountersModule.get_encounter.handle().foes[0].type, _outcome.ambush)


func _visit() -> void:
	PlacesModule.enter_place.handle(_me, _place_id)
