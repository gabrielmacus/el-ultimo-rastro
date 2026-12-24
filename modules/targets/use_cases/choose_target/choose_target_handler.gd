class_name ChooseTargetHandler
extends RefCounted
## Elige una sola cosa entre todo lo que está al alcance, sin importar qué es: lo que tiene más cerca y hacia donde mira.
## Lo que se resalta, el cartel y la tecla leen esto.

const ASIDE := 8.0    # metros que pesa tenerlo a un costado (atrás, el doble): girar alcanza para elegir
const AT_FEET := 0.5  # metros: más cerca que esto casi no importa para dónde mira...
const HALF := 0.5     # ...y cuenta como si estuviera así de corrido
const BETTER := 0.4   # metros: cambia solo si el otro es claramente mejor

var _board: TargetBoard
var _get_position: GetPositionHandler
var _get_facing: GetFacingHandler


func _init(board: TargetBoard, get_position: GetPositionHandler, get_facing: GetFacingHandler) -> void:
	_board = board
	_get_position = get_position
	_get_facing = get_facing


## Null si no hay nada al alcance.
func handle(explorer_id: int) -> TargetData:
	var here := _get_position.handle(explorer_id)
	var facing := Vector2(_get_facing.handle(explorer_id)).normalized()
	var best: TargetData = null
	var kept: TargetData = null
	for target in _board.at_reach(here):
		if target.is_same(_board.current):
			kept = target
		if best == null or _cost(target, here, facing) < _cost(best, here, facing):
			best = target
	var is_better := kept == null or _cost(best, here, facing) < _cost(kept, here, facing) - BETTER
	if _board.is_in_use:
		_board.current = kept   # si se alejó, no pasa a otra cosa
	else:
		_board.current = best if is_better else kept
	return _board.current


func _cost(target: TargetData, here: Vector2, facing: Vector2) -> float:
	var distance := maxf(0, here.distance_to(target.position) - target.width)
	var aside := 1 - facing.dot(here.direction_to(target.position))
	return distance + ASIDE * lerpf(HALF, aside, minf(1, distance / AT_FEET))
