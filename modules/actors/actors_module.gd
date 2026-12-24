class_name ActorsModule
extends RefCounted
## Registro del módulo: crea los datos y los casos de uso que llama la pantalla.

static var add_actor: AddActorHandler
static var get_position: GetPositionHandler
static var get_facing: GetFacingHandler
static var add_explorer: AddExplorerHandler
static var get_pace: GetPaceHandler
static var move_actor: MoveActorHandler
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
	EventBus.subscribe(MapGeneratedEvent, func(event: MapGeneratedEvent) -> void: get_pace.open(event.map))
