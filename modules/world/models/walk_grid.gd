class_name WalkGrid
extends RefCounted
## Por dónde se puede caminar, en puntos cada medio metro: lo que choca ocupa los que tiene cerca.

const STEP := 0.5   # metros entre puntos
const BODY := 0.4   # metros que hay que dejarle a quien camina
const TIGHT := 0.36   # y lo justo para pasar rozando, cuando va derecho

var _grid: AStarGrid2D   # null = todavía no hay mapa
var _blocked: Dictionary[Vector2i, int] = {}   # cuántas cosas ocupan cada punto
var _obstacles: Dictionary[int, Array] = {}
var _outlines: Dictionary[int, PackedVector2Array] = {}
var _near: Dictionary[Vector2i, Array] = {}   # qué cosas tiene cerca cada punto
var _map: MapData
var _next_id := 1


func open(map: MapData) -> void:
	_blocked.clear()
	_obstacles.clear()
	_outlines.clear()
	_near.clear()
	_map = map
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(0, 0, roundi(map.size / STEP) + 1, roundi(map.size / STEP) + 1)
	_grid.cell_size = Vector2.ONE * STEP
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x in _grid.region.size.x:
		for y in _grid.region.size.y:
			_grid.set_point_solid(Vector2i(x, y), not _has_ground(Vector2(x, y) * STEP, BODY))


func add(outline: PackedVector2Array) -> int:
	var points: Array[Vector2i] = []
	if _grid != null and not outline.is_empty():
		var box := Rect2(outline[0], Vector2.ZERO)
		for corner in outline:
			box = box.expand(corner)
		box = box.grow(BODY + STEP)
		for x in range(ceili(box.position.x / STEP), floori(box.end.x / STEP) + 1):
			for y in range(ceili(box.position.y / STEP), floori(box.end.y / STEP) + 1):
				var point := Vector2i(x, y)
				if not _near.has(point):
					_near[point] = []
				_near[point].append(_next_id)
				if _grid.is_in_boundsv(point) and (_blocked.has(point) or not _grid.is_point_solid(point)) \
						and _touches(outline, Vector2(point) * STEP):
					points.append(point)
	for point in points:
		_blocked[point] = _blocked.get(point, 0) + 1
		_grid.set_point_solid(point)
	_obstacles[_next_id] = points
	_outlines[_next_id] = outline
	_next_id += 1
	return _next_id - 1


func remove(id: int) -> void:
	for point: Vector2i in _obstacles.get(id, []):
		_blocked[point] -= 1
		if _blocked[point] == 0:
			_blocked.erase(point)
			_grid.set_point_solid(point, false)
	_obstacles.erase(id)
	_outlines.erase(id)


## Si se puede ir derecho. Se mide contra la forma de cada cosa y no contra los puntos: si no, parecía que se pasaba y se
## quedaba trabado en la esquina.
func is_clear(from: Vector2, to: Vector2) -> bool:
	if _grid == null:
		return true
	var steps := maxi(1, ceili(from.distance_to(to) / (STEP / 2)))
	var seen: Dictionary[int, bool] = {}
	for i in range(1, steps + 1):
		var place := from.lerp(to, float(i) / steps)
		if not _has_ground(place, TIGHT):
			return false
		for id: int in _near.get(_nearest(place), []):
			if seen.has(id) or not _outlines.has(id):
				continue
			seen[id] = true
			if _crosses(_outlines[id], from, to):
				return false
	return true


## Los puntos por donde pasar. Si no se llega, hasta lo más cerca que se pueda.
func way(from: Vector2, to: Vector2) -> PackedVector2Array:
	var last := _grid.region.size - Vector2i.ONE
	return _grid.get_point_path(_nearest_free(from.clamp(Vector2.ZERO, last * STEP)), _nearest(to).clamp(Vector2i.ZERO, last), true)


## Todos los puntos a los que se llega caminando desde un lugar.
func reached_from(place: Vector2) -> Dictionary[Vector2i, bool]:
	var reached: Dictionary[Vector2i, bool] = {_nearest(place): true}
	var pending: Array[Vector2i] = [_nearest(place)]
	while not pending.is_empty():
		var point: Vector2i = pending.pop_back()
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next := point + side
			if not reached.has(next) and is_free(next):
				reached[next] = true
				pending.append(next)
	return reached


func is_free(point: Vector2i) -> bool:
	return _grid.is_in_boundsv(point) and not _grid.is_point_solid(point)


# Si parado ahí se choca con ese contorno
func _touches(outline: PackedVector2Array, place: Vector2) -> bool:
	if Geometry2D.is_point_in_polygon(place, outline):
		return true
	for i in outline.size():
		var closest := Geometry2D.get_closest_point_to_segment(place, outline[i], outline[(i + 1) % outline.size()])
		if closest.distance_to(place) < BODY:
			return true
	return false


func _nearest(position: Vector2) -> Vector2i:
	return Vector2i((position / STEP).round())


# El punto libre más cercano: quien está pegado a algo tiene ocupado el suyo
func _nearest_free(place: Vector2) -> Vector2i:
	var middle := _nearest(place)
	var best := middle
	var shortest := INF
	for x in range(-2, 3):
		for y in range(-2, 3):
			var point := middle + Vector2i(x, y)
			var distance := place.distance_to(Vector2(point) * STEP)
			if distance < shortest and is_free(point):
				shortest = distance
				best = point
	return best


# Si yendo derecho se choca con ese contorno
func _crosses(outline: PackedVector2Array, from: Vector2, to: Vector2) -> bool:
	if Geometry2D.is_point_in_polygon(from, outline) or Geometry2D.is_point_in_polygon(to, outline):
		return true
	for i in outline.size():
		var closest := Geometry2D.get_closest_points_between_segments(from, to, outline[i], outline[(i + 1) % outline.size()])
		if closest[0].distance_to(closest[1]) < TIGHT:
			return true
	return false


func _has_ground(position: Vector2, body: float) -> bool:
	for corner: Vector2 in [Vector2(-body, -body), Vector2(body, -body), Vector2(-body, body), Vector2(body, body)]:
		if not _map.is_walkable(Vector2i((position + corner).floor())):
			return false
	return true
