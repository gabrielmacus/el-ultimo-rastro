class_name GatheringModule
extends RefCounted
## Registro del módulo: crea los datos, los casos de uso y lo que reacciona a otros módulos. Va después de
## TargetsModule, donde ofrece lo que hay para juntar, y de EnergyModule, DayModule y LoreModule: les pregunta cuánta energía
## queda, si es de noche y si quien junta conoce las plantas.

static var add_source: AddSourceHandler
static var find_source: FindSourceHandler
static var check_source: CheckSourceHandler
static var gather_resource: GatherResourceHandler
static var has_resources: HasResourcesHandler
static var count_resource: CountResourceHandler

static var _offer_sources: OfferSourcesHandler
static var _spend_resources: SpendResourcesHandler
static var _bring_resources: BringResourcesHandler
static var _lose_half: LoseHalfHandler


static func register() -> void:
	var sources := SourceRepository.new()
	var inventory := Inventory.new()
	var effort := Effort.new(EnergyModule.get_energy, DayModule.get_day)
	add_source = AddSourceHandler.new(sources)
	find_source = FindSourceHandler.new(sources, inventory, effort)
	check_source = CheckSourceHandler.new(sources, inventory, effort)
	gather_resource = GatherResourceHandler.new(sources, inventory, effort, LoreModule.knows)
	has_resources = HasResourcesHandler.new(inventory)
	count_resource = CountResourceHandler.new(inventory)
	_spend_resources = SpendResourcesHandler.new(inventory)
	_bring_resources = BringResourcesHandler.new(inventory)
	_lose_half = LoseHalfHandler.new(inventory)
	_offer_sources = OfferSourcesHandler.new(sources)
	TargetsModule.add_offer.handle(_offer_sources.handle)
	EventBus.subscribe(MapGeneratedEvent, func(_event: MapGeneratedEvent) -> void: sources.clear())
	EventBus.subscribe(ExplorerJoinedEvent,
		func(event: ExplorerJoinedEvent) -> void: _bring_resources.handle(event.kit.resources))
	EventBus.subscribe(AnimalFellEvent,
		func(event: AnimalFellEvent) -> void: _bring_resources.handle(event.type.loot))
	EventBus.subscribe(ExplorerBeatenEvent, func(_event: ExplorerBeatenEvent) -> void: _lose_half.handle())
	EventBus.subscribe(EncounterEndedEvent, func(event: EncounterEndedEvent) -> void:
		if event.result == EncounterResult.Kind.LOST:
			_lose_half.handle())
	EventBus.subscribe(FireLitEvent,
		func(event: FireLitEvent) -> void: _spend_resources.handle(event.cost))
	EventBus.subscribe(CardCraftedEvent,
		func(event: CardCraftedEvent) -> void: _spend_resources.handle(event.recipe.ingredients))
	EventBus.subscribe(CardRepairedEvent,
		func(event: CardRepairedEvent) -> void: _spend_resources.handle(event.type.repair_cost))
	EventBus.subscribe(OptionChosenEvent, func(event: OptionChosenEvent) -> void:
		_spend_resources.handle(event.option.resources)
		_bring_resources.handle(event.outcome.resources))
	EventBus.subscribe(BelongingsFoundEvent,
		func(event: BelongingsFoundEvent) -> void: _bring_resources.handle(event.treasure.type.resources))
	EventBus.subscribe(RuinLeftEvent,
		func(event: RuinLeftEvent) -> void: _bring_resources.handle(event.resources))
	EventBus.subscribe(ItemOfferedEvent, func(event: ItemOfferedEvent) -> void:
		if event.answer == TradeAnswer.Kind.ACCEPTED:
			_spend_resources.handle({event.trade.asks: event.trade.amount})
			_bring_resources.handle(event.trade.resources))
	EventBus.subscribe(ItemCookedEvent,
		func(event: ItemCookedEvent) -> void: _spend_resources.handle({event.item: 1}))
	EventBus.subscribe(ItemBrewedEvent, func(event: ItemBrewedEvent) -> void:
		_spend_resources.handle(event.brew.ingredients)
		_bring_resources.handle({event.brew.gives: 1}))
	EventBus.subscribe(ItemUsedEvent,
		func(event: ItemUsedEvent) -> void: _spend_resources.handle({event.item: 1}))
