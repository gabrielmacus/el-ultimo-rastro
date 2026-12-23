class_name TraceWayHandler
extends RefCounted
## Consulta: todos los puntos del camino entre dos lugares, rodeando lo que haya en el medio.

var _grid: WalkGrid


func _init(grid: WalkGrid) -> void:
	_grid = grid


func handle(from: Vector2, to: Vector2) -> PackedVector2Array:
	return _grid.way(from, to)
