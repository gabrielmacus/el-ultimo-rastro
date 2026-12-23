class_name AddActorHandler
extends RefCounted
## Alta de alguien que se mueve y no es explorador. Devuelve su identificador.

var _actors: ActorRepository


func _init(actors: ActorRepository) -> void:
	_actors = actors


func handle(position: Vector2, speed: float) -> int:
	return _actors.add(ActorData.new(position, speed))
