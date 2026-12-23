extends GutTest

const ANA := 1
const BETO := 2

var _energy: EnergyRepository
var _changes: Array[EnergyChangedEvent] = []


func before_each() -> void:
	EventBus.clear()
	_changes.clear()
	EventBus.subscribe(EnergyChangedEvent, func(event: EnergyChangedEvent) -> void: _changes.append(event))
	_energy = EnergyRepository.new()
	var add := AddEnergyHandler.new(_energy)
	add.handle(ExplorerJoinedEvent.new(ANA, StartingKit.new()))
	add.handle(ExplorerJoinedEvent.new(BETO, StartingKit.new()))


func after_all() -> void:
	EventBus.clear()


func test_gathering_only_tires_who_gathered() -> void:
	SpendEnergyHandler.new(_energy).handle(ResourceGatheredEvent.new(ANA, 1, ResourceType.new(), 1, 1, 15, 0))

	assert_eq(_energy.energy_of(ANA), 85)
	assert_eq(_energy.energy_of(BETO), 100)
	assert_eq(_changes.size(), 1)


func test_something_free_changes_nothing() -> void:
	SpendEnergyHandler.new(_energy).handle(ResourceGatheredEvent.new(ANA, 1, ResourceType.new(), 1, 1, 0, 0))

	assert_eq(_changes.size(), 0)


func test_eating_recovers_what_the_food_says() -> void:
	_energy.change(ANA, -50)
	var fruit := ResourceType.new()
	fruit.energy_when_used = 10

	RecoverByEatingHandler.new(_energy).handle(ItemUsedEvent.new(ANA, fruit))

	assert_eq(_energy.energy_of(ANA), 60)


func test_resting_recovers_everyone_up_to_the_maximum() -> void:
	_energy.change(ANA, -90)
	_energy.change(BETO, -20)

	RecoverByRestingHandler.new(_energy).handle(50)

	assert_eq(_energy.energy_of(ANA), 60)
	assert_eq(_energy.energy_of(BETO), 100)
