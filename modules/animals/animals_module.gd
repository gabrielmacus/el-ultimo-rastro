class_name AnimalsModule
extends RefCounted
## Registro del módulo: crea los datos, los casos de uso y lo que reacciona a otros módulos. Va después de
## ActorsModule, WorldModule, DayModule y CampModule: les pregunta dónde está cada uno, por dónde se pasa, la hora y si
## hay fuego. También por eso escucha el final de un encuentro cuando el reloj ya avanzó.

static var start_populating: StartPopulatingHandler
static var guide_animal: GuideAnimalHandler
static var get_mood: GetMoodHandler

static var _populate: PopulateHandler
static var _finish_encounter: FinishEncounterHandler
static var _ambush: AmbushHandler
static var _adopt: AdoptTribesmanHandler


static func register() -> void:
	var animals := AnimalRepository.new()
	var random := RandomNumberGenerator.new()
	start_populating = StartPopulatingHandler.new(animals)
	guide_animal = GuideAnimalHandler.new(
		animals, ActorsModule.get_position, ActorsModule.get_pace, DayModule.get_day, CampModule.get_camp,
		Steering.new(WorldModule.find_way, random), random)
	get_mood = GetMoodHandler.new(animals)
	_populate = PopulateHandler.new(animals, ActorsModule.add_actor, ActorsModule.get_position, random)
	_finish_encounter = FinishEncounterHandler.new(animals, DayModule.get_day, Clash.new(animals, random))
	_ambush = AmbushHandler.new(
		animals, ActorsModule.add_actor, Company.new(animals, ActorsModule.get_position))
	_adopt = AdoptTribesmanHandler.new(animals)
	EventBus.subscribe(TribesmanAppearedEvent, _adopt.handle)
	EventBus.subscribe(WelcomeChangedEvent, _adopt.change_welcome)
	EventBus.subscribe(PlaceLeftEvent, _ambush.handle)
	EventBus.subscribe(ExplorerJoinedEvent,
		func(event: ExplorerJoinedEvent) -> void: animals.explorers.append(event.explorer_id))
	EventBus.subscribe(MapGeneratedEvent, func(_event: MapGeneratedEvent) -> void:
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
	EventBus.subscribe(EncounterEndedEvent, _finish_encounter.handle)
