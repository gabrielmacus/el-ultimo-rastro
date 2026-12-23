class_name ActorRepository
extends RefCounted
## Todos los actores, por su identificador. Es propio del juego (no el de Godot) para poder guardar partidas.

var _actors: Dictionary[int, ActorData] = {}
var _last_id := 0


func add(actor: ActorData) -> int:
	_last_id += 1
	_actors[_last_id] = actor
	return _last_id


func get_actor(id: int) -> ActorData:
	return _actors[id]
