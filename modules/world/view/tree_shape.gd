@tool
class_name TreeShape
extends Node2D
## Dibujo provisorio de un árbol.

const TRUNK := Color("7a5230")
const LEAVES := Color("1f6b3a")
const LEAVES_LIGHT := Color("2c8a4c")


func _draw() -> void:
	draw_colored_polygon(IsoProjection.circle_to_screen(0.9), Color(0, 0, 0, 0.25))
	draw_rect(Rect2(-7, -62, 14, 66), TRUNK)
	draw_circle(Vector2(0, -88), 40, LEAVES)
	draw_circle(Vector2(-8, -98), 24, LEAVES_LIGHT)
