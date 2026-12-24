class_name HazardsModule
extends RefCounted
## Registro del módulo: los peligros del entorno. Valen igual para todos los que andan por el mapa. Va después de ActorsModule,
## WorldModule y HealthModule: les pregunta dónde está cada uno, por dónde se pasa y cuánta vida le queda.

static var run_hazards: RunHazardsHandler
static var place_hazards: PlaceHazardsHandler
static var _lay_hazard: LayHazardHandler
static var _roll_rock: RollRockHandler

static var _shut_hollow: ShutHollowHandler


static func register() -> void:
	var hazards := HazardRepository.new()
	run_hazards = RunHazardsHandler.new(hazards, ActorsModule.get_position, HealthModule.get_health)
	place_hazards = PlaceHazardsHandler.new(
		hazards, ActorsModule.get_position, WorldModule.trace_way, RandomNumberGenerator.new())
	_lay_hazard = LayHazardHandler.new(hazards)
	_roll_rock = RollRockHandler.new(hazards)
	_shut_hollow = ShutHollowHandler.new(hazards)
	EventBus.subscribe(MapGeneratedEvent, func(event: MapGeneratedEvent) -> void:
		hazards.map = event.map
		for id: int in hazards.held.keys() + hazards.falling.keys() + hazards.beaten.keys():
			EventBus.publish(ActorFreedEvent.new(id))
		hazards.clear())
	EventBus.subscribe(ExplorerJoinedEvent,
		func(event: ExplorerJoinedEvent) -> void: hazards.explorers.append(event.explorer_id))
	EventBus.subscribe(AnimalAppearedEvent, func(event: AnimalAppearedEvent) -> void:
		hazards.others[event.animal_id] = event.type.side
		if event.type.temper != Temper.Kind.FLEES:
			hazards.fierce.append(event.animal_id))
	EventBus.subscribe(TribesmanAppearedEvent,
		func(event: TribesmanAppearedEvent) -> void: hazards.others[event.id] = event.tribe.fighter.side)
	EventBus.subscribe(AnimalLeftEvent, func(event: AnimalLeftEvent) -> void:
		hazards.others.erase(event.animal_id)
		hazards.fierce.erase(event.animal_id)
		hazards.held.erase(event.animal_id)
		hazards.falling.erase(event.animal_id)
		hazards.climbing.erase(event.animal_id))
	EventBus.subscribe(TrapSetEvent, func(event: TrapSetEvent) -> void:
		if event.type.speed > 0:
			_roll_rock.handle(event.type, event.way)
		else:
			_lay_hazard.handle(event.type, event.way[0], event.leads_to))
	EventBus.subscribe(RuinDugEvent, func(event: RuinDugEvent) -> void: hazards.hollows.merge(event.ruin.hollows()))
	EventBus.subscribe(RuinShutEvent, func(event: RuinShutEvent) -> void: _shut_hollow.handle(event.ruin.bounds()))
