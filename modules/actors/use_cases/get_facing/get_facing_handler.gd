class_name GetFacingHandler
extends RefCounted
## Consulta: hacia dónde mira un actor, en el plano del mundo. La usan también otros módulos.

var _actors: ActorRepository


func _init(actors: ActorRepository) -> void:
	_actors = actors


func handle(id: int) -> Vector2i:
	return _actors.get_actor(id).facing
