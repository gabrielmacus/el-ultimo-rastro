class_name GetConditionHandler
extends RefCounted
## Consulta: si alguien está atrapado o rengo. La usan también otros módulos.

const SLIPS := 6.0    # qué tan rápido resbala hasta el fondo
const CLIMBS := 1.35   # metros por segundo, al trepar

var _actors: ActorRepository


func _init(actors: ActorRepository) -> void:
	_actors = actors


func is_held(id: int) -> bool:
	return _actors.get_actor(id).is_held


func is_walking(id: int) -> bool:
	return _actors.get_actor(id).is_walking


## Si está en el fondo de lo que lo atrapó, y no saliendo.
func is_down(id: int) -> bool:
	return is_held(id) and _actors.get_actor(id).held_wide > 0 and _actors.get_actor(id).climbs_to == Vector2.INF


## Si cayó a otro lado y todavía no se levanta.
func is_dazed(id: int) -> bool:
	return is_held(id) and _actors.get_actor(id).held_wide == 0


## El medio de lo que lo atrapó.
func held_at(id: int) -> Vector2:
	return _actors.get_actor(id).held_at


## Metros del medio al borde.
func held_wide(id: int) -> float:
	return _actors.get_actor(id).held_wide


## A cuánto resbala, en metros por segundo, hasta el medio de lo que lo atrapó, o hasta afuera si ya trepa. Suelto, nada.
func slips(id: int) -> Vector2:
	var actor := _actors.get_actor(id)
	if not actor.is_held:
		return Vector2.ZERO
	if actor.climbs_to == Vector2.INF:
		return (actor.held_at - actor.position) * SLIPS
	return ((actor.climbs_to - actor.position) * SLIPS).limit_length(CLIMBS)


func is_lame(id: int) -> bool:
	return _actors.get_actor(id).is_lame
