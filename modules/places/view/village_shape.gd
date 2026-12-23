@tool
class_name VillageShape
extends Node2D
## Dibujo provisorio de una aldea: dos chozas alrededor de un fuego.

const STRAW := Color("c9a55a")
const WALL := Color("8a6238")


func _draw() -> void:
	_draw_hut(Vector2(-52, -14), 0.85)
	_draw_hut(Vector2(44, -20), 0.95)
	draw_circle(Vector2(-2, 12), 13, Color("4d4032"), true, -1, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-9, 13), Vector2(-3, -13), Vector2(1, -4), Vector2(5, -17), Vector2(8, 13)]), Color("f0932f"))
	draw_colored_polygon(PackedVector2Array([Vector2(-4, 13), Vector2(1, -3), Vector2(5, 13)]), Color("ffe08a"))


func _draw_hut(foot: Vector2, scale_by: float) -> void:
	draw_set_transform(foot, 0, Vector2.ONE * scale_by)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-30, 0), Vector2(-28, -34), Vector2(28, -34), Vector2(30, 0), Vector2(0, 10)]), WALL)
	draw_colored_polygon(PackedVector2Array([Vector2(-9, 7), Vector2(-8, -20), Vector2(8, -20), Vector2(9, 7)]), Color("2e2118"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-44, -28), Vector2(-3, -80), Vector2(3, -80), Vector2(44, -28), Vector2(0, -16)]), STRAW)
	draw_colored_polygon(PackedVector2Array([Vector2(3, -80), Vector2(44, -28), Vector2(0, -16)]), STRAW.darkened(0.18))
	for x: float in [-26.0, -13.0, 13.0, 26.0]:
		draw_line(Vector2(x * 0.1, -76), Vector2(x, -23), STRAW.darkened(0.3), 1.5, true)
	draw_set_transform(Vector2.ZERO)
