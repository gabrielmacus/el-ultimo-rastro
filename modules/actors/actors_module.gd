class_name ActorsModule
extends RefCounted
## Registro del módulo: crea los datos y los casos de uso que llama la pantalla.

static var add_actor: AddActorHandler
static var get_position: GetPositionHandler
static var add_explorer: AddExplorerHandler
static var move_actor: MoveActorHandler
static var place_actor: PlaceActorHandler


static func register() -> void:
	var actors := ActorRepository.new()
	add_actor = AddActorHandler.new(actors)
	get_position = GetPositionHandler.new(actors)
	add_explorer = AddExplorerHandler.new(actors)
	move_actor = MoveActorHandler.new(actors)
	place_actor = PlaceActorHandler.new(actors)
