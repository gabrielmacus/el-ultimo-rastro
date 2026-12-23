@tool
class_name CampfireShape
extends Node2D
## Dibujo provisorio de un alto en el camino: un fuego chico y un par de troncos.


func _draw() -> void:
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(side * 46, 2), Vector2(side * 22, 10), Color("7a5232"), 11, true)
		draw_circle(Vector2(side * 46, 2), 5.5, Color("c9a46a"), true, -1, true)
	draw_circle(Vector2(0, 0), 13, Color("4d4032"), true, -1, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-8, 2), Vector2(-3, -24), Vector2(1, -14), Vector2(5, -28), Vector2(9, 2)]), Color("f0932f"))
	draw_colored_polygon(PackedVector2Array([Vector2(-4, 2), Vector2(1, -12), Vector2(5, 2)]), Color("ffe08a"))
