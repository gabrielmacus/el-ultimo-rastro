class_name GetPaceHandler
extends RefCounted
## Consulta: qué parte de su velocidad lleva un actor. En una escalera, o rengo, va más despacio; atrapado o con un espasmo, no se mueve.

const ON_A_SLOPE := 0.5
const LAME := 0.6

var _actors: ActorRepository
var _map: MapData


func _init(actors: ActorRepository) -> void:
	_actors = actors


func open(map: MapData) -> void:
	_map = map


## Si hace ruido al andar.
func is_heard(id: int) -> bool:
	return _actors.get_actor(id).is_walking and not _actors.get_actor(id).is_quiet


func handle(id: int) -> float:
	var actor := _actors.get_actor(id)
	if actor.is_held or actor.is_seized:
		return 0.0
	var pace := LAME if actor.is_lame else 1.0
	return pace * (ON_A_SLOPE if _map != null and _map.is_slope(actor.position) else 1.0)
