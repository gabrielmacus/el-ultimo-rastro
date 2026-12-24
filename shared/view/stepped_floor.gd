class_name SteppedFloor
extends Node2D
## El piso que responde a las pisadas de cualquiera: en la tierra quedan huellas, que se borran. A quien sabe leer rastros le duran
## mucho más, y también las ve en el pasto.

const ALL := &"stepped_floors"
const CELL := 64.0       # píxeles
const FADES := 5.0       # segundos que dura una huella
const READ_FADES := 40.0  # y para quien sabe leerlas
const REDRAWS := 0.2     # segundos: duran tanto que no hace falta pintarlas en cada cuadro
const DARK := 0.3
const READ_DARK := 0.6
const PRINT := Color(0.16, 0.09, 0.05)
const CRUSHED := Color(0.72, 0.78, 0.42)   # el pasto aplastado

## Qué piso hay en ese lugar de la pantalla. Lo pone quien arma el mapa.
var kind_of := func(_place: Vector2) -> FloorKind.Kind: return FloorKind.Kind.HARD

## Si quien juega sabe leer rastros.
var is_read := false

var _now := 0.0
var _redraws_in := 0.0
var _litter: Dictionary[Vector2i, Array] = {}   # por celda, los montones de hojas
var _prints: Array[Vector4] = []                # dónde, cuándo, y si fue en el pasto


func _ready() -> void:
	add_to_group(ALL)


func forget() -> void:
	_litter.clear()
	_prints.clear()
	queue_redraw()


func add_litter(area: Rect2) -> void:
	var cell := _cell_of(area.get_center())
	if not _litter.has(cell):
		_litter[cell] = []
	_litter[cell].append(area)


## Qué hay debajo de un pie en ese lugar. Arriba de algo elevado siempre es piso duro.
static func kind_at(tree: SceneTree, place: Vector2) -> FloorKind.Kind:
	var stepped: SteppedFloor = tree.get_first_node_in_group(ALL)
	if stepped == null or RaisedFloor.height_at(tree, place) > 0:
		return FloorKind.Kind.HARD
	return FloorKind.Kind.LITTER if stepped._is_litter(place) else stepped.kind_of.call(place)


static func step(tree: SceneTree, place: Vector2) -> void:
	var stepped: SteppedFloor = tree.get_first_node_in_group(ALL)
	var kind := kind_at(tree, place)
	if kind == FloorKind.Kind.DIRT or (kind == FloorKind.Kind.GRASS and stepped.is_read):
		stepped._prints.append(Vector4(place.x, place.y, stepped._now, 1 if kind == FloorKind.Kind.GRASS else 0))


## Cuántas huellas se ven.
func count_prints() -> int:
	return _prints.size()


func _process(delta: float) -> void:
	_now += delta
	_redraws_in -= delta
	if _prints.is_empty() or (is_read and _redraws_in > 0):
		return
	_redraws_in = REDRAWS
	var gone := 0
	while gone < _prints.size() and _now - _prints[gone].z > _lasts():
		gone += 1
	_prints = _prints.slice(gone)
	queue_redraw()


func _lasts() -> float:
	return READ_FADES if is_read else FADES


func _draw() -> void:
	var seen := (get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(CELL)
	for mark in _prints:
		if not seen.has_point(Vector2(mark.x, mark.y)):
			continue
		var color := Color(CRUSHED if mark.w > 0 else PRINT, (READ_DARK if is_read else DARK) * (1 - (_now - mark.z) / _lasts()))
		var at := Vector2(mark.x, mark.y).round()
		var large := 1.7 if is_read else 1.0
		draw_rect(Rect2(at + Vector2(-3, -2) * large, Vector2(4, 2) * large), color)
		draw_rect(Rect2(at + Vector2(-2, 0) * large, Vector2(5, 1) * large), color)


func _is_litter(place: Vector2) -> bool:
	var cell := _cell_of(place)
	for x in range(-1, 2):
		for y in range(-1, 2):
			for area: Rect2 in _litter.get(cell + Vector2i(x, y), []):
				if ((place - area.get_center()) / (area.size / 2)).length() < 1:
					return true
	return false


static func _cell_of(place: Vector2) -> Vector2i:
	return Vector2i((place / CELL).floor())
