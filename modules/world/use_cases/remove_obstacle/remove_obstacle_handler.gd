class_name RemoveObstacleHandler
extends RefCounted
## Lo que no se atravesaba ya no está.

var _grid: WalkGrid


func _init(grid: WalkGrid) -> void:
	_grid = grid


func handle(id: int) -> void:
	_grid.remove(id)
