class_name GetPaceHandler
extends RefCounted
## Consulta: qué parte de su velocidad lleva un actor. En una escalera, o rengo, va más despacio; atrapado o con un espasmo, no se mueve.

const ON_A_SLOPE := 0.5
const LAME := 0.6

var _actors: ActorRepository
var _raised: Array[ThingPlacement] = []   # lo que se sube del mapa: se pregunta en cada paso, así que no se busca entre todo


func _init(actors: ActorRepository) -> void:
	_actors = actors


func open(map: MapData) -> void:
	_raised = map.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind.raised != null)


## Si hace ruido al andar.
func is_heard(id: int) -> bool:
	return _actors.get_actor(id).is_walking and not _actors.get_actor(id).is_quiet


## Si no se puede mover: en un pozo, o con un espasmo.
func is_stuck(id: int) -> bool:
	var actor := _actors.get_actor(id)
	return actor.is_held or actor.is_seized


func handle(id: int) -> float:
	if is_stuck(id):
		return 0.0
	var actor := _actors.get_actor(id)
	var pace := LAME if actor.is_lame else 1.0
	return pace * (ON_A_SLOPE if _is_on_a_slope(actor.position) else 1.0)


func _is_on_a_slope(place: Vector2) -> bool:
	for thing in _raised:
		if thing.kind.raised.is_slope(place - thing.position):
			return true
	return false
