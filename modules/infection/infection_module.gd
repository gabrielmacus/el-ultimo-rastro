class_name InfectionModule
extends RefCounted
## Registro del módulo: crea los datos, los casos de uso y lo que reacciona a otros módulos. Va después de
## HealthModule y EncountersModule: les pregunta por la vida y cómo va la pelea.

static var get_infection: GetInfectionHandler
static var has_spoken: HasSpokenHandler
static var can_listen: CanListenHandler
static var listen: ListenHandler
static var run_spasms: RunSpasmsHandler

static var _cure: CureHandler
static var _spread: SpreadHandler
static var _tempt: TemptHandler


static func register() -> void:
	var infections := InfectionRepository.new()
	get_infection = GetInfectionHandler.new(infections)
	has_spoken = HasSpokenHandler.new(infections)
	can_listen = CanListenHandler.new(infections, EncountersModule.get_encounter)
	listen = ListenHandler.new(infections, can_listen)
	run_spasms = RunSpasmsHandler.new(
		infections, ActorsModule.get_condition, AnimalsModule.is_hunted, RandomNumberGenerator.new())
	_cure = CureHandler.new(infections)
	_spread = SpreadHandler.new(infections)
	_tempt = TemptHandler.new(
		infections, EncountersModule.get_encounter, HealthModule.get_health, HealthModule.get_maximum)
	EventBus.subscribe(ExplorerJoinedEvent,
		func(event: ExplorerJoinedEvent) -> void: infections.begin(event.explorer_id, event.kit.infection))
	EventBus.subscribe(ZoneReachedEvent, _spread.on_zone_reached)
	EventBus.subscribe(TurnStartedEvent, func(_event: TurnStartedEvent) -> void: _tempt.handle())
	EventBus.subscribe(RuinEnteredEvent, func(event: RuinEnteredEvent) -> void: run_spasms.shelter(event.explorer_id, true))
	EventBus.subscribe(RuinLeftEvent, func(event: RuinLeftEvent) -> void: run_spasms.shelter(event.explorer_id, false))
	EventBus.subscribe(ItemUsedEvent, _cure.handle)
	EventBus.subscribe(OptionChosenEvent, _spread.handle)
