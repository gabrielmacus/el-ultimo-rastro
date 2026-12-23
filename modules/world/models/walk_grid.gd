class_name WalkGrid
extends RefCounted
## Por dónde se puede caminar, en puntos cada medio metro: lo que choca ocupa los que tiene cerca.

const STEP := 0.5   # metros entre puntos
const BODY := 0.4   # metros que hay que dejarle a quien camina

var _grid: AStarGrid2D   # null = todavía no hay mapa
var _blocked: Dictionary[Vector2i, int] = {}   # cuántas cosas ocupan cada punto
var _obstacles: Dictionary[int, Array] = {}
var _next_id := 1


func open(map: MapData) -> void:
	_blocked.clear()
	_obstacles.clear()
	_grid = AStarGrid2D.new()
	_grid.region = Rect2i(0, 0, roundi(map.size / STEP) + 1, roundi(map.size / STEP) + 1)
	_grid.cell_size = Vector2.ONE * STEP
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	for x in _grid.region.size.x:
		for y in _grid.region.size.y:
			_grid.set_point_solid(Vector2i(x, y), not _has_ground(map, Vector2(x, y) * STEP))


func add(position: Vector2, radius: float) -> int:
	var points: Array[Vector2i] = []
	if _grid != null:
		var reach := radius + BODY
		for x in range(ceili((position.x - reach) / STEP), floori((position.x + reach) / STEP) + 1):
			for y in range(ceili((position.y - reach) / STEP), floori((position.y + reach) / STEP) + 1):
				var point := Vector2i(x, y)
				if _grid.is_in_boundsv(point) and position.distance_to(Vector2(point) * STEP) < reach \
						and (_blocked.has(point) or not _grid.is_point_solid(point)):
					points.append(point)
	for point in points:
		_blocked[point] = _blocked.get(point, 0) + 1
		_grid.set_point_solid(point)
	_obstacles[_next_id] = points
	_next_id += 1
	return _next_id - 1


func remove(id: int) -> void:
	for point: Vector2i in _obstacles.get(id, []):
		_blocked[point] -= 1
		if _blocked[point] == 0:
			_blocked.erase(point)
			_grid.set_point_solid(point, false)
	_obstacles.erase(id)


## Si se puede ir derecho.
func is_clear(from: Vector2, to: Vector2) -> bool:
	if _grid == null:
		return true
	var steps := ceili(from.distance_to(to) / (STEP / 2))
	for i in range(1, steps + 1):
		var point := _nearest(from.lerp(to, float(i) / steps))
		if not _grid.is_in_boundsv(point) or _grid.is_point_solid(point):
			return false
	return true


## Los puntos por donde pasar. Si no se llega, hasta lo más cerca que se pueda.
func way(from: Vector2, to: Vector2) -> PackedVector2Array:
	var last := _grid.region.size - Vector2i.ONE
	return _grid.get_point_path(_nearest(from).clamp(Vector2i.ZERO, last), _nearest(to).clamp(Vector2i.ZERO, last), true)


func _nearest(position: Vector2) -> Vector2i:
	return Vector2i((position / STEP).round())


func _has_ground(map: MapData, position: Vector2) -> bool:
	for corner: Vector2 in [Vector2(-BODY, -BODY), Vector2(BODY, -BODY), Vector2(-BODY, BODY), Vector2(BODY, BODY)]:
		if not map.is_walkable(Vector2i((position + corner).floor())):
			return false
	return true
