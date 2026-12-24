class_name RuinsModule
extends RefCounted
## Registro del módulo: las ruinas que se recorren por dentro. Va después de TargetsModule, donde ofrece lo que se puede sacar, y
## de ActorsModule y HealthModule: les pregunta dónde está cada uno y cuánta vida le queda.

static var dig_ruins: DigRuinsHandler
static var run_ruins: RunRuinsHandler
static var find_ruin: FindRuinHandler
static var run_chamber: RunChamberHandler
static var run_collapse: RunCollapseHandler
static var keep_watch: KeepWatchHandler

static var _offer_treasures: OfferTreasuresHandler
static var _take_treasure: TakeTreasureHandler
static var _offer_mechanisms: OfferMechanismsHandler
static var _use_mechanism: UseMechanismHandler
static var _start_collapse: StartCollapseHandler
static var _enter_ruin: EnterRuinHandler
static var _crawl_out: CrawlOutHandler
static var _follow_rock: FollowRockHandler
static var _reveal_ruin: RevealRuinHandler


static func register() -> void:
	var ruins := RuinRepository.new()
	dig_ruins = DigRuinsHandler.new(ruins)
	run_ruins = RunRuinsHandler.new(ruins, ActorsModule.get_position)
	find_ruin = FindRuinHandler.new(ruins)
	run_chamber = RunChamberHandler.new(ruins, ActorsModule.get_position, HealthModule.get_health)
	run_collapse = RunCollapseHandler.new(ruins, ActorsModule.get_position, HealthModule.get_health)
	keep_watch = KeepWatchHandler.new(ruins, ActorsModule.get_position, ActorsModule.add_actor)
	_start_collapse = StartCollapseHandler.new()
	_offer_mechanisms = OfferMechanismsHandler.new(ruins)
	_use_mechanism = UseMechanismHandler.new(ruins)
	_offer_treasures = OfferTreasuresHandler.new(ruins)
	_take_treasure = TakeTreasureHandler.new(ruins)
	_enter_ruin = EnterRuinHandler.new(ruins)
	_crawl_out = CrawlOutHandler.new(ruins, HealthModule.get_health)
	_follow_rock = FollowRockHandler.new(ruins)
	_reveal_ruin = RevealRuinHandler.new(ruins)
	TargetsModule.add_offer.handle(_offer_treasures.handle)
	TargetsModule.add_offer.handle(_offer_mechanisms.handle)
	EventBus.subscribe(MapGeneratedEvent, func(_event: MapGeneratedEvent) -> void:
		for ruin in ruins.ruins:
			for id: int in ruin.leaving:
				RuinExit.leave(id, ruin, false, true)
		ruins.ruins.clear())
	EventBus.subscribe(ExplorerJoinedEvent,
		func(event: ExplorerJoinedEvent) -> void: ruins.explorers.append(event.explorer_id))
	EventBus.subscribe(AnimalAppearedEvent, func(event: AnimalAppearedEvent) -> void: ruins.others.append(event.animal_id))
	EventBus.subscribe(TribesmanAppearedEvent, func(event: TribesmanAppearedEvent) -> void: ruins.others.append(event.id))
	EventBus.subscribe(AnimalLeftEvent, func(event: AnimalLeftEvent) -> void: ruins.others.erase(event.animal_id))
	EventBus.subscribe(OptionChosenEvent, _reveal_ruin.handle)
	EventBus.subscribe(TargetUsedEvent, _take_treasure.handle)
	EventBus.subscribe(TargetUsedEvent, _use_mechanism.handle)
	EventBus.subscribe(TreasureTakenEvent, _start_collapse.handle)   # antes que las pantallas: ellas preguntan si se cae
	EventBus.subscribe(RuinDugEvent, keep_watch.appear)
	EventBus.subscribe(TreasureTakenEvent, keep_watch.on_treasure_taken)
	EventBus.subscribe(RuinEnteredEvent, keep_watch.on_entered)
	EventBus.subscribe(RuinCollapsingEvent, keep_watch.on_collapsing)
	EventBus.subscribe(RuinLeftEvent, keep_watch.rest)
	EventBus.subscribe(AnimalLeftEvent, keep_watch.forget)
	# Perdió una pelea adentro: ya despertó en el campamento
	EventBus.subscribe(WokeUpEvent, func(_event: WokeUpEvent) -> void:
		for ruin in ruins.ruins:
			for id: int in ruin.inside.duplicate():
				RuinExit.leave(id, ruin, true, true))
	# Se va a otra zona por el fondo, con lo que lleva: sale recién cuando llega
	EventBus.subscribe(PlaceLeftEvent, func(event: PlaceLeftEvent) -> void:
		var ruin := ruins.around(event.explorer_id)
		if ruin != null and event.outcome != null and event.outcome.opens_way:
			ruin.leaving.append(event.explorer_id))
	EventBus.subscribe(ActorSentEvent, _enter_ruin.handle)
	EventBus.subscribe(ActorStruckEvent, _crawl_out.handle)
	EventBus.subscribe(RockSetOffEvent, _follow_rock.handle)
