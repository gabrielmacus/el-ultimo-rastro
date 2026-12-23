class_name ObstacleView
extends StaticBody2D
## Algo que no se atraviesa. Choca por su base, que puede ser de varias partes, y avisa a las reglas para que los que
## caminan solos lo rodeen. Deja de frenar cuando se saca.

var outlines: Array[PackedVector2Array] = []   # metros del mapa

var _ids: Array[int] = []


func _ready() -> void:
	for outline in outlines:
		var collision := CollisionPolygon2D.new()
		var points := PackedVector2Array()
		for point in outline:
			points.append(IsoProjection.to_screen(point) - global_position)
		collision.polygon = points
		add_child(collision)
		_ids.append(WorldModule.add_obstacle.handle(outline))


func _exit_tree() -> void:
	for id in _ids:
		WorldModule.remove_obstacle.handle(id)
	_ids.clear()
