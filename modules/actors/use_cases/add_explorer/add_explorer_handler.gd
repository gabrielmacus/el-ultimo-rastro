class_name AddExplorerHandler
extends RefCounted
## Alta de un explorador. Devuelve su identificador; los demás módulos le dan energía, cartas y recursos.

var _actors: ActorRepository


func _init(actors: ActorRepository) -> void:
	_actors = actors


func handle(position: Vector2, speed: float, kit: StartingKit) -> int:
	var id := _actors.add(ActorData.new(position, speed))
	EventBus.publish(ExplorerJoinedEvent.new(id, kit))
	return id
