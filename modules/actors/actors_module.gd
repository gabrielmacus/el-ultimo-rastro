class_name ActorsModule
extends RefCounted
## Registro del módulo: crea los datos y los casos de uso que llama la pantalla.

static var add_actor: AddActorHandler
static var get_position: GetPositionHandler
static var get_facing: GetFacingHandler
static var add_explorer: AddExplorerHandler
static var get_pace: GetPaceHandler
static var move_actor: MoveActorHandler
static var get_condition: GetConditionHandler
static var place_actor: PlaceActorHandler


static func register() -> void:
	var actors := ActorRepository.new()
	add_actor = AddActorHandler.new(actors)
	get_position = GetPositionHandler.new(actors)
	get_facing = GetFacingHandler.new(actors)
	add_explorer = AddExplorerHandler.new(actors)
	get_pace = GetPaceHandler.new(actors)
	move_actor = MoveActorHandler.new(actors, get_pace)
	place_actor = PlaceActorHandler.new(actors)
	get_condition = GetConditionHandler.new(actors)
	var suffer := SufferHazardHandler.new(actors)
	var explorers: Array[int] = []
	EventBus.subscribe(ExplorerJoinedEvent, func(event: ExplorerJoinedEvent) -> void: explorers.append(event.explorer_id))
	EventBus.subscribe(ActorFellEvent, suffer.fall)
	EventBus.subscribe(ActorStruckEvent, suffer.handle)
	EventBus.subscribe(ActorSentEvent, suffer.land_elsewhere)
	EventBus.subscribe(ActorSentEvent,
		func(event: ActorSentEvent) -> void: place_actor.handle(event.actor_id, event.position))
	EventBus.subscribe(ActorClimbedEvent, suffer.climb)
	EventBus.subscribe(ActorFreedEvent, suffer.let_go)
	EventBus.subscribe(SpasmEvent, suffer.seize)
	EventBus.subscribe(RestedEvent, func(_event: RestedEvent) -> void: suffer.heal(explorers))
	EventBus.subscribe(SleptEvent, func(_event: SleptEvent) -> void: suffer.heal(explorers))
	EventBus.subscribe(WokeUpEvent, func(_event: WokeUpEvent) -> void: suffer.heal(explorers))
	EventBus.subscribe(MapGeneratedEvent, func(event: MapGeneratedEvent) -> void: get_pace.open(event.map))
