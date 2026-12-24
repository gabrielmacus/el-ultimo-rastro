class_name EnergyModule
extends RefCounted
## Registro del módulo: crea los datos, los casos de uso y lo que reacciona a otros módulos.

const ENERGY_AFTER_LOSING := 50

static var get_energy: GetEnergyHandler

static var _add_energy: AddEnergyHandler
static var _spend_energy: SpendEnergyHandler
static var _recover_by_eating: RecoverByEatingHandler
static var _recover_by_resting: RecoverByRestingHandler
static var _change_by_choice: ChangeByChoiceHandler


static func register() -> void:
	var energy := EnergyRepository.new()
	get_energy = GetEnergyHandler.new(energy)
	_add_energy = AddEnergyHandler.new(energy)
	_spend_energy = SpendEnergyHandler.new(energy)
	_recover_by_eating = RecoverByEatingHandler.new(energy)
	_recover_by_resting = RecoverByRestingHandler.new(energy)
	_change_by_choice = ChangeByChoiceHandler.new(energy)
	EventBus.subscribe(ExplorerJoinedEvent, _add_energy.handle)
	EventBus.subscribe(ResourceGatheredEvent, _spend_energy.handle)
	EventBus.subscribe(ItemUsedEvent,
		func(event: ItemUsedEvent) -> void: _recover_by_eating.handle(event.explorer_id, event.item))
	EventBus.subscribe(ItemCookedEvent,
		func(event: ItemCookedEvent) -> void: _recover_by_eating.handle(event.explorer_id, event.item))
	EventBus.subscribe(OptionChosenEvent, _change_by_choice.handle)
	EventBus.subscribe(SleptEvent,
		func(event: SleptEvent) -> void: _recover_by_resting.handle(event.energy_recovered))
	EventBus.subscribe(WokeUpEvent,
		func(_event: WokeUpEvent) -> void: _recover_by_resting.handle(ENERGY_AFTER_LOSING))
	EventBus.subscribe(RestedEvent,
		func(event: RestedEvent) -> void: _recover_by_resting.handle(event.energy_recovered))
