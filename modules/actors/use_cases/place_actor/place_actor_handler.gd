class_name PlaceActorHandler
extends RefCounted
## La pantalla avisa dónde quedó un actor después de moverse y chocar.

var _actors: ActorRepository


func _init(actors: ActorRepository) -> void:
	_actors = actors


func handle(id: int, position: Vector2) -> void:
	_actors.get_actor(id).position = position
