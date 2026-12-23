class_name FireShape
extends Node2D
## La fogata.


func _draw() -> void:
	draw_line(Vector2(-13, 4), Vector2(13, -4), Color(0.36, 0.23, 0.14), 6)
	draw_line(Vector2(-13, -4), Vector2(13, 4), Color(0.42, 0.27, 0.16), 6)
	draw_colored_polygon([Vector2(-9, 0), Vector2(0, -30), Vector2(9, 0)], Color(0.95, 0.45, 0.12))
	draw_colored_polygon([Vector2(-5, 0), Vector2(0, -17), Vector2(5, 0)], Color(1, 0.85, 0.35))
