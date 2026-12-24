extends GutTest

const ME := 1

var _sources: SourceRepository
var _inventory: Inventory
var _gather: GatherResourceHandler
var _find: FindSourceHandler
var _energy: EnergyRepository
var _day: DayData
var _lores: LoreRepository
var _add: AddSourceHandler
var _gathered: Array[ResourceGatheredEvent] = []
var _depleted: Array[SourceDepletedEvent] = []


func before_each() -> void:
	EventBus.clear()
	_gathered.clear()
	_depleted.clear()
	EventBus.subscribe(ResourceGatheredEvent, func(event: ResourceGatheredEvent) -> void: _gathered.append(event))
	EventBus.subscribe(SourceDepletedEvent, func(event: SourceDepletedEvent) -> void: _depleted.append(event))
	_sources = SourceRepository.new()
	_inventory = Inventory.new()
	_energy = EnergyRepository.new()
	_energy.add(ME)
	_day = DayData.new()
	_lores = LoreRepository.new()
	var effort := Effort.new(GetEnergyHandler.new(_energy), GetDayHandler.new(_day))
	_gather = GatherResourceHandler.new(_sources, _inventory, effort, KnowsLoreHandler.new(_lores))
	_find = FindSourceHandler.new(_sources, _inventory, effort)
	_add = AddSourceHandler.new(_sources)


func after_all() -> void:
	EventBus.clear()


func test_who_knows_the_plants_gets_more_from_the_same_one() -> void:
	var herb := _resource(&"herb")
	var plant := _source(herb, 1, 0)
	plant.amount_when_known = 2
	plant.known_by = Lore.Kind.PLANTS
	var id := _add.handle(plant, Vector2.ZERO)
	_gather.handle(ME, id)
	assert_eq(_inventory.amount_of(herb), 1)
	_lores.add(ME, Lore.Kind.PLANTS)
	_gather.handle(ME, id)
	assert_eq(_inventory.amount_of(herb), 3)


func test_gathering_adds_what_the_source_gives() -> void:
	var wood := _resource(&"wood")

	_gather.handle(ME, _add.handle(_source(wood, 2, 1), Vector2.ZERO))

	assert_eq(_inventory.amount_of(wood), 2)
	assert_eq(_gathered.size(), 1)
	assert_eq(_gathered[0].total, 2)


func test_a_source_runs_out_after_its_uses() -> void:
	var rock := _add.handle(_source(_resource(&"stone"), 1, 2), Vector2.ZERO)

	_gather.handle(ME, rock)
	assert_eq(_depleted.size(), 0)
	_gather.handle(ME, rock)
	assert_eq(_depleted.size(), 1)
	_gather.handle(ME, rock)

	assert_eq(_gathered.size(), 2)
	assert_null(_find.handle(ME, Vector2.ZERO))


func test_an_endless_source_never_runs_out() -> void:
	var river := _add.handle(_source(_resource(&"water"), 1, 0), Vector2.ZERO)

	for i in 50:
		_gather.handle(ME, river)

	assert_eq(_gathered.size(), 50)
	assert_eq(_depleted.size(), 0)


func test_takes_only_what_fits() -> void:
	var water := _resource(&"water", &"water", 3)
	var river := _add.handle(_source(water, 2, 0), Vector2.ZERO)

	for i in 3:
		_gather.handle(ME, river)

	assert_eq(_inventory.amount_of(water), 3)
	assert_eq(_gathered.size(), 2)
	assert_false(_find.handle(ME, Vector2.ZERO).fits)


func test_a_full_inventory_does_not_wear_the_source_out() -> void:
	var fruit := _resource(&"fruit", &"food", 1)
	_gather.handle(ME, _add.handle(_source(fruit, 1, 1), Vector2.ZERO))
	var bush := _add.handle(_source(fruit, 1, 1), Vector2.ZERO)

	_gather.handle(ME, bush)

	assert_true(_sources.has_source(bush))


func test_without_enough_energy_nothing_happens() -> void:
	var type := _source(_resource(&"wood"), 2, 1)
	type.energy_cost = 15
	var tree := _add.handle(type, Vector2.ZERO)
	_energy.change(ME, 14 - EnergyRepository.MAXIMUM)

	_gather.handle(ME, tree)
	assert_eq(_gathered.size(), 0)
	assert_true(_sources.has_source(tree))
	assert_false(_find.handle(ME, Vector2.ZERO).has_energy)

	_energy.change(ME, 1)
	_gather.handle(ME, tree)
	assert_eq(_gathered[0].energy_cost, 15)


func test_at_night_it_costs_twice() -> void:
	var type := _source(_resource(&"wood"), 2, 0)
	type.energy_cost = 15
	var tree := _add.handle(type, Vector2.ZERO)
	_day.minutes = DayPhase.NIGHT_START

	assert_eq(_find.handle(ME, Vector2.ZERO).energy_cost, 30)
	_gather.handle(ME, tree)
	assert_eq(_gathered[0].energy_cost, 30)

	_energy.change(ME, 29 - EnergyRepository.MAXIMUM)
	_gather.handle(ME, tree)
	assert_eq(_gathered.size(), 1)


func test_spending_takes_every_resource_of_the_cost() -> void:
	var wood := _resource(&"wood")
	var fiber := _resource(&"fiber")
	_inventory.add(wood, 3)
	_inventory.add(fiber, 1)
	var has := HasResourcesHandler.new(_inventory)
	assert_true(has.handle({wood: 2, fiber: 1}))

	SpendResourcesHandler.new(_inventory).handle({wood: 2, fiber: 1})

	assert_eq(_inventory.amount_of(wood), 1)
	assert_eq(_inventory.amount_of(fiber), 0)
	assert_false(has.handle({wood: 1, fiber: 1}))


func test_a_family_counts_all_its_types() -> void:
	var healing := _resource(&"healing_herb", &"herbs")
	var poison := _resource(&"poison_herb", &"herbs")
	_inventory.add(healing, 2)
	_inventory.add(poison, 1)
	_inventory.add(_resource(&"wood"), 5)

	assert_eq(_inventory.amount_of_family(&"herbs"), 3)


func test_offers_the_closest_within_reach() -> void:
	var wood := _source(_resource(&"wood"), 1, 1)
	_add.handle(wood, Vector2(1.2, 0))
	var closest := _add.handle(wood, Vector2(0, 0.5))

	assert_eq(_find.handle(ME, Vector2.ZERO).id, closest)
	assert_null(_find.handle(ME, Vector2(10, 10)))


func _resource(id: StringName, family: StringName = id, max_carried: int = 0) -> ResourceType:
	var resource := ResourceType.new()
	resource.id = id
	resource.family = family
	resource.max_carried = max_carried
	return resource


func _source(resource: ResourceType, amount: int, uses: int) -> ResourceSourceType:
	var source := ResourceSourceType.new()
	source.resource = resource
	source.amount = amount
	source.uses = uses
	return source
