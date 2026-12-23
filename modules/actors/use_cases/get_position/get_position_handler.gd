class_name GetPositionHandler
extends RefCounted
## Consulta: dónde está un actor, en metros. La usan también otros módulos.

var _actors: ActorRepository


func _init(actors: ActorRepository) -> void:
	_actors = actors


func handle(id: int) -> Vector2:
	return _actors.get_actor(id).position
