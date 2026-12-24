class_name CardsModule
extends RefCounted
## Registro del módulo: crea los datos, los casos de uso y lo que reacciona a otros módulos. Va después de
## GatheringModule y CampModule: les pregunta si alcanzan los recursos y si se está acampando.

static var get_cards: GetCardsHandler
static var craft_card: CraftCardHandler
static var can_repair: CanRepairHandler
static var repair_card: RepairCardHandler
static var knows_rule: KnowsRuleHandler

static var _bring_cards: BringCardsHandler
static var _wear_card: WearCardHandler
static var _receive_cards: ReceiveCardsHandler
static var _lose_gift: LoseGiftHandler
static var _learn_rule: LearnRuleHandler


static func register() -> void:
	var cards := CardRepository.new()
	var learned := LearnedRuleRepository.new()
	get_cards = GetCardsHandler.new(cards)
	craft_card = CraftCardHandler.new(cards, GatheringModule.has_resources, CampModule.is_camping)
	can_repair = CanRepairHandler.new(CampModule.is_camping, GatheringModule.has_resources)
	repair_card = RepairCardHandler.new(can_repair)
	knows_rule = KnowsRuleHandler.new(learned)
	_learn_rule = LearnRuleHandler.new(learned)
	_bring_cards = BringCardsHandler.new(cards)
	_wear_card = WearCardHandler.new(cards)
	_receive_cards = ReceiveCardsHandler.new(cards)
	_lose_gift = LoseGiftHandler.new(cards)
	EventBus.subscribe(CardPlayedEvent, _wear_card.handle)
	EventBus.subscribe(CardPlayedEvent, _learn_rule.handle)
	EventBus.subscribe(ExplorerJoinedEvent, _bring_cards.handle)
	EventBus.subscribe(InfectionSpreadEvent, func(event: InfectionSpreadEvent) -> void:
		if event.gift != null:
			_receive_cards.handle(event.explorer_id, [event.gift]))
	EventBus.subscribe(OptionChosenEvent,
		func(event: OptionChosenEvent) -> void: _receive_cards.handle(event.explorer_id, event.outcome.cards))
	EventBus.subscribe(RuinLeftEvent,
		func(event: RuinLeftEvent) -> void: _receive_cards.handle(event.explorer_id, event.cards))
	EventBus.subscribe(BelongingsFoundEvent,
		func(event: BelongingsFoundEvent) -> void: _receive_cards.handle(event.explorer_id, event.treasure.type.cards))
	EventBus.subscribe(ItemOfferedEvent, func(event: ItemOfferedEvent) -> void:
		if event.answer == TradeAnswer.Kind.ACCEPTED and event.trade.card != null:
			_receive_cards.handle(event.explorer_id, [event.trade.card]))
	EventBus.subscribe(RewardTakenEvent,
		func(event: RewardTakenEvent) -> void: _receive_cards.handle(event.explorer_id, [event.type]))
	EventBus.subscribe(InfectionRecededEvent, _lose_gift.handle)
