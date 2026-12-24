class_name AnimalsModule
extends RefCounted
## Registro del módulo: crea los datos, los casos de uso y lo que reacciona a otros módulos. Va después de
## ActorsModule, WorldModule, DayModule, CampModule y HealthModule: les pregunta dónde está cada uno, por dónde se pasa, la
## hora, si hay fuego y cuánta vida les queda. También por eso escucha el final de un encuentro cuando el reloj ya avanzó.

static var start_populating: StartPopulatingHandler
static var guide_animal: GuideAnimalHandler
static var get_mood: GetMoodHandler
static var get_rival: GetRivalHandler
static var is_hunted: IsHuntedHandler
static var get_clash_time: GetClashTimeHandler

static var _populate: PopulateHandler
static var _finish_encounter: FinishEncounterHandler
static var _ambush: AmbushHandler
static var _provoke: ProvokeHandler
static var _be_crushed: BeCrushedHandler
static var _limp_away: LimpAwayHandler
static var _adopt: AdoptTribesmanHandler
static var _adopt_dweller: AdoptDwellerHandler


static func register() -> void:
	var animals := AnimalRepository.new()
	var random := RandomNumberGenerator.new()
	start_populating = StartPopulatingHandler.new(animals)
	guide_animal = GuideAnimalHandler.new(
		animals, ActorsModule.get_position, ActorsModule.get_pace, DayModule.get_day, CampModule.get_camp,
		Steering.new(WorldModule.find_way, random), HealthModule.get_health, random)
	get_mood = GetMoodHandler.new(animals)
	get_rival = GetRivalHandler.new(animals)
	is_hunted = IsHuntedHandler.new(animals)
	get_clash_time = GetClashTimeHandler.new(animals)
	_populate = PopulateHandler.new(animals, ActorsModule.add_actor, ActorsModule.get_position, random)
	_finish_encounter = FinishEncounterHandler.new(animals, DayModule.get_day, Clash.new(animals, HealthModule.get_health, random))
	_ambush = AmbushHandler.new(
		animals, ActorsModule.add_actor, Company.new(animals, ActorsModule.get_position))
	_adopt = AdoptTribesmanHandler.new(animals)
	_adopt_dweller = AdoptDwellerHandler.new(animals)
	EventBus.subscribe(DwellerAppearedEvent, _adopt_dweller.handle)
	EventBus.subscribe(DwellerStirredEvent, _adopt_dweller.stir)
	EventBus.subscribe(TribesmanAppearedEvent, _adopt.handle)
	EventBus.subscribe(MarkNoticedEvent, func(event: MarkNoticedEvent) -> void:
		if animals.has_animal(event.tribesman_id):
			animals.get_animal(event.tribesman_id).still_for = MarkNoticedEvent.STARES)
	EventBus.subscribe(WelcomeChangedEvent, _adopt.change_welcome)
	EventBus.subscribe(PlaceLeftEvent, _ambush.handle)
	_provoke = ProvokeHandler.new(animals, ActorsModule.get_position, Company.new(animals, ActorsModule.get_position))
	EventBus.subscribe(PlaceLeftEvent, _provoke.handle)
	EventBus.subscribe(ExplorerJoinedEvent,
		func(event: ExplorerJoinedEvent) -> void: animals.explorers.append(event.explorer_id))
	EventBus.subscribe(HazardLaidEvent, func(event: HazardLaidEvent) -> void: animals.holes.append(event.hazard))
	EventBus.subscribe(MapGeneratedEvent, func(_event: MapGeneratedEvent) -> void:
		animals.holes.clear()
		for id in animals.ids():
			animals.remove(id)
			EventBus.publish(AnimalLeftEvent.new(id)))
	EventBus.subscribe(AnimalsNeededEvent, func(_event: AnimalsNeededEvent) -> void: _populate.handle())
	EventBus.subscribe(DayStartedEvent, func(_event: DayStartedEvent) -> void: _populate.handle())
	EventBus.subscribe(AnimalFellEvent, func(event: AnimalFellEvent) -> void:
		animals.remove(event.animal_id)
		EventBus.publish(AnimalLeftEvent.new(event.animal_id)))
	EventBus.subscribe(AllyFellEvent, func(event: AllyFellEvent) -> void:
		animals.remove(event.ally_id)
		EventBus.publish(AnimalLeftEvent.new(event.ally_id)))
	_be_crushed = BeCrushedHandler.new(animals, HealthModule.get_health, ActorsModule.get_position)
	EventBus.subscribe(ActorStruckEvent, _be_crushed.handle)
	_limp_away = LimpAwayHandler.new(animals, DayModule.get_day)
	EventBus.subscribe(ActorFreedEvent, _limp_away.handle)
	EventBus.subscribe(EncounterEndedEvent, _finish_encounter.handle)
