class_name TribesModule
extends RefCounted
## Registro del módulo: las tribus de la zona, su gente, lo que piensan del explorador y cómo lo reciben. Cómo caminan y con quién se
## pelean es lo mismo que para los animales, y está en AnimalsModule. Va después de ActorsModule e InfectionModule: les
## pregunta dónde está cada uno y si el explorador lleva raíces.

static var settle_tribes: SettleTribesHandler
static var get_opinion: GetOpinionHandler
static var get_attitude: GetAttitudeHandler
static var get_host: GetHostHandler
static var get_guards: GetGuardsHandler
static var notice_mark: NoticeMarkHandler

static var _populate: PopulateTribesHandler
static var _review_welcome: ReviewWelcomeHandler
static var _remember_deed: RememberDeedHandler


static func register() -> void:
	var tribes := TribeRepository.new()
	var random := RandomNumberGenerator.new()
	get_opinion = GetOpinionHandler.new(tribes)
	get_attitude = GetAttitudeHandler.new(tribes, get_opinion, InfectionModule.get_infection)
	get_host = GetHostHandler.new(tribes)
	get_guards = GetGuardsHandler.new(tribes)
	notice_mark = NoticeMarkHandler.new(tribes, ActorsModule.get_position, InfectionModule.get_infection)
	_populate = PopulateTribesHandler.new(
		tribes, ActorsModule.add_actor, ActorsModule.get_position, get_attitude, random)
	_review_welcome = ReviewWelcomeHandler.new(tribes, get_opinion, get_attitude)
	settle_tribes = SettleTribesHandler.new(tribes, get_attitude, _review_welcome, _populate, random)
	_remember_deed = RememberDeedHandler.new(
		tribes, ActorsModule.get_position, get_opinion, get_host, _review_welcome)
	EventBus.subscribe(ExplorerJoinedEvent,
		func(event: ExplorerJoinedEvent) -> void: tribes.explorers.append(event.explorer_id))
	EventBus.subscribe(AnimalLeftEvent, func(event: AnimalLeftEvent) -> void: tribes.remove(event.animal_id))
	EventBus.subscribe(DayStartedEvent, func(_event: DayStartedEvent) -> void:
		_remember_deed.spread_news()
		_populate.handle())
	EventBus.subscribe(ZoneReachedEvent, func(_event: ZoneReachedEvent) -> void: _remember_deed.spread_news())
	EventBus.subscribe(InfectionSpreadEvent,
		func(event: InfectionSpreadEvent) -> void: _review_welcome.handle(event.explorer_id, Deed.Kind.ROOTS))
	EventBus.subscribe(InfectionRecededEvent,
		func(event: InfectionRecededEvent) -> void: _review_welcome.handle(event.explorer_id, Deed.Kind.ROOTS))
	EventBus.subscribe(PlaceEnteredEvent, _remember_deed.on_place_entered)
	EventBus.subscribe(ItemOfferedEvent, _remember_deed.on_item_offered)
	EventBus.subscribe(OptionChosenEvent, _remember_deed.on_option_chosen)
	EventBus.subscribe(AnimalFellEvent, _remember_deed.on_fell)
	EventBus.subscribe(ResourceGatheredEvent, _remember_deed.on_gathered)
	EventBus.subscribe(ExplorerCaughtEvent, _remember_deed.on_caught)
	EventBus.subscribe(AllyFellEvent, _remember_deed.on_ally_fell)
	EventBus.subscribe(EncounterEndedEvent, _remember_deed.on_encounter_ended)
