extends GutTest
## Usar cosas de la mochila, con los módulos juntos.

var _me: int
var _item: ResourceType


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
	BackpackModule.register()
	_item = ResourceType.new()
	var kit := StartingKit.new()
	kit.resources = {_item: 3}
	_me = ActorsModule.add_explorer.handle(Vector2.ZERO, 4, kit)


func after_all() -> void:
	EventBus.clear()


func test_food_is_eaten_anywhere_and_never_wasted() -> void:
	_item.energy_when_used = 10
	EventBus.publish(ResourceGatheredEvent.new(_me, 0, _item, 0, 3, 15, 0))

	for i in 3:
		BackpackModule.use_item.handle(_me, _item)

	assert_eq(EnergyModule.get_energy.handle(_me), 100)
	assert_eq(_left(), 1)


func test_something_that_heals() -> void:
	_item.health_when_used = 3
	EventBus.publish(ActorHurtEvent.new(_me, 5))

	BackpackModule.use_item.handle(_me, _item)

	assert_eq(HealthModule.get_health.handle(_me), 18)
	assert_eq(_left(), 2)


func test_the_remedy_takes_a_root_back_with_its_card() -> void:
	_item.cures_infection = true
	InfectionModule._cure._infections.grow(_me, CardType.new())
	EventBus.publish(InfectionSpreadEvent.new(_me, 1, InfectionRepository.HEALTH_COST, _gift()))
	assert_eq(HealthModule.get_maximum.handle(_me), 18)

	BackpackModule.use_item.handle(_me, _item)
	BackpackModule.use_item.handle(_me, _item)

	assert_eq(InfectionModule.get_infection.handle(_me), 0)
	assert_eq(HealthModule.get_maximum.handle(_me), 20)
	assert_eq(CardsModule.get_cards.handle(_me).size(), 0)
	assert_eq(_left(), 2, "sin raíces no se gasta")


func test_a_material_is_not_used() -> void:
	EventBus.publish(ActorHurtEvent.new(_me, 5))

	BackpackModule.use_item.handle(_me, _item)

	assert_eq(_left(), 3)


func _gift() -> CardType:
	return InfectionModule._cure._infections._gifts[_me][0]


func _left() -> int:
	return GatheringModule.count_resource.handle(_item)
