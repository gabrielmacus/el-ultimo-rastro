class_name GetConditionHandler
extends RefCounted
## Consulta: si alguien está atrapado o rengo. La usan también otros módulos.

const SLIPS := 6.0   # qué tan rápido resbala hasta el fondo

var _actors: ActorRepository


func _init(actors: ActorRepository) -> void:
	_actors = actors


func is_held(id: int) -> bool:
	return _actors.get_actor(id).is_held


## A cuánto resbala, en metros por segundo, hasta el medio de lo que lo atrapó. Suelto, nada.
func slips(id: int) -> Vector2:
	var actor := _actors.get_actor(id)
	return (actor.held_at - actor.position) * SLIPS if actor.is_held else Vector2.ZERO


func is_lame(id: int) -> bool:
	return _actors.get_actor(id).is_lame
