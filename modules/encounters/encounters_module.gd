class_name EncountersModule
extends RefCounted
## Registro del módulo: crea los datos, los casos de uso y lo que reacciona a otros módulos. Va después de
## CardsModule y HealthModule: les pregunta por el mazo y la vida.

static var get_encounter: GetEncounterHandler
static var get_reward: GetRewardHandler
static var play_card: PlayCardHandler
static var swap_card: SwapCardHandler
static var end_turn: EndTurnHandler
static var flee: FleeHandler
static var take_reward: TakeRewardHandler

static var _start_encounter: StartEncounterHandler
static var _take_card: TakeCardHandler
static var _offer_reward: OfferRewardHandler


static func register() -> void:
	var encounters := EncounterRepository.new()
	var animal_turn := AnimalTurn.new(HealthModule.get_health)
	get_encounter = GetEncounterHandler.new(encounters)
	get_reward = GetRewardHandler.new(encounters)
	play_card = PlayCardHandler.new(encounters, animal_turn)
	swap_card = SwapCardHandler.new(encounters)
	end_turn = EndTurnHandler.new(encounters, HealthModule.get_health, animal_turn)
	flee = FleeHandler.new(encounters, HealthModule.get_health, animal_turn)
	_start_encounter = StartEncounterHandler.new(encounters, CardsModule.get_cards, RandomNumberGenerator.new())
	take_reward = TakeRewardHandler.new(encounters)
	_offer_reward = OfferRewardHandler.new(encounters, RandomNumberGenerator.new())
	_take_card = TakeCardHandler.new(encounters)
	EventBus.subscribe(ExplorerCaughtEvent, _start_encounter.handle)
	EventBus.subscribe(EncounterEndedEvent, _offer_reward.handle)
	EventBus.subscribe(CardReceivedEvent, _take_card.handle)
