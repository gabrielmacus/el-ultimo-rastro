@tool
class_name RockShape
extends Node2D
## Dibujo provisorio de una roca.

const SIDE := Color("6d7480")
const LIGHT := Color("959daa")


func _draw() -> void:
	draw_colored_polygon(IsoProjection.circle_to_screen(0.75), Color(0, 0, 0, 0.25))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-30, 2), Vector2(-24, -20), Vector2(-4, -32), Vector2(20, -24), Vector2(30, 0), Vector2(6, 14),
	]), SIDE)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-24, -20), Vector2(-4, -32), Vector2(20, -24), Vector2(2, -12),
	]), LIGHT)
