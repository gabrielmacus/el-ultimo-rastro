class_name AddObstacleHandler
extends RefCounted
## Algo del mapa que no se atraviesa. Devuelve su identificador, para sacarlo.

var _grid: WalkGrid


func _init(grid: WalkGrid) -> void:
	_grid = grid


func handle(position: Vector2, radius: float) -> int:
	return _grid.add(position, radius)
