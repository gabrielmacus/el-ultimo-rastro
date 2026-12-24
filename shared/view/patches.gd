class_name Patches
extends Node2D
## Muchas cosas quietas del mapa, repartidas en pedazos. Solo existen para la pantalla los pedazos cercanos a la cámara: son
## miles, y ordenarlas a todas en cada cuadro es lo que más pesa. Se ve igual.

const SIDE := 512.0     # píxeles
const MARGIN := 420.0   # píxeles alrededor de lo que se ve: lo que mide un árbol, y una sombra larga

var _patches: Dictionary[Vector2i, Node2D] = {}
var _seen := Rect2i()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## El pedazo donde va algo que está en ese lugar, contado desde este nodo.
func at(place: Vector2) -> Node2D:
	var cell := Vector2i((place / SIDE).floor())
	if not _patches.has(cell):
		var patch := Node2D.new()
		patch.y_sort_enabled = y_sort_enabled
		patch.visible = _seen.has_point(cell)
		_patches[cell] = patch
		add_child(patch)
	return _patches[cell]


func clear() -> void:
	for patch: Node2D in _patches.values():
		remove_child(patch)
		patch.queue_free()
	_patches.clear()


## Todo lo que hay, en todos los pedazos.
func all() -> Array[Node]:
	var found: Array[Node] = []
	for patch: Node2D in _patches.values():
		found.append_array(patch.get_children())
	return found


func _process(_delta: float) -> void:
	var view := (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(MARGIN)
	var from := Vector2i((view.position / SIDE).floor())
	var seen := Rect2i(from, Vector2i((view.end / SIDE).floor()) - from + Vector2i.ONE)
	if seen == _seen:
		return
	_seen = seen
	for cell in _patches:
		_patches[cell].visible = _seen.has_point(cell)
