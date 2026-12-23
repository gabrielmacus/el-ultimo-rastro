class_name AddObstacleHandler
extends RefCounted
## Algo del mapa que no se atraviesa. Devuelve su identificador, para sacarlo.

var _grid: WalkGrid


func _init(grid: WalkGrid) -> void:
	_grid = grid


## El contorno de su base, en metros.
func handle(outline: PackedVector2Array) -> int:
	return _grid.add(outline)
