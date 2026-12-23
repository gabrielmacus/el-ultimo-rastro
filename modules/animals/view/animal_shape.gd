@tool
class_name AnimalShape
extends Node2D
## Dibujo provisorio de un felino, mirando a la derecha.

@export var fur := Color(0.85, 0.6, 0.22)
@export var spots := Color(0.35, 0.22, 0.1)
@export var eyes := Color(0.75, 1, 0.4)


func _draw() -> void:
	draw_set_transform(Vector2(0, 0), 0, Vector2(1, 0.4))
	draw_circle(Vector2.ZERO, 26, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	for x: float in [-17, -9, 9, 16]:
		draw_line(Vector2(x, -12), Vector2(x, 0), fur.darkened(0.2), 5)
	draw_polyline([Vector2(-20, -18), Vector2(-32, -24), Vector2(-36, -36)] as PackedVector2Array, fur, 4)
	draw_set_transform(Vector2(0, -18), 0, Vector2(1, 0.42))
	draw_circle(Vector2.ZERO, 23, fur)
	draw_set_transform(Vector2.ZERO)
	for spot: Vector2 in [Vector2(-13, -20), Vector2(-5, -16), Vector2(2, -22), Vector2(9, -17), Vector2(-9, -13)] as Array[Vector2]:
		draw_circle(spot, 2.4, spots)
	draw_circle(Vector2(15, -33), 4, fur.darkened(0.2))
	draw_circle(Vector2(25, -32), 4, fur.darkened(0.2))
	draw_circle(Vector2(21, -26), 9, fur)
	draw_circle(Vector2(28, -23), 4, fur.lightened(0.4))
	draw_circle(Vector2(23, -28), 1.8, eyes)
