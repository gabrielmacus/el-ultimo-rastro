class_name GetPaceHandler
extends RefCounted
## Consulta: qué parte de su velocidad lleva un actor según el piso. En una escalera, todos van más despacio.

const ON_A_SLOPE := 0.5

var _actors: ActorRepository
var _map: MapData


func _init(actors: ActorRepository) -> void:
	_actors = actors


func open(map: MapData) -> void:
	_map = map


func handle(id: int) -> float:
	return ON_A_SLOPE if _map != null and _map.is_slope(_actors.get_actor(id).position) else 1.0
