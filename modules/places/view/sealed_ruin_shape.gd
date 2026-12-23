@tool
class_name SealedRuinShape
extends Node2D
## Dibujo provisorio de una ruina cerrada: un portal de piedra tallada, con musgo.

const STONE := Color("a59b7e")
const MOSS := Color("5f8a48")


func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([
		Vector2(-66, 0), Vector2(-54, -58), Vector2(54, -58), Vector2(66, 0), Vector2(0, 18)]), STONE.darkened(0.3))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-44, -58), Vector2(-34, -88), Vector2(34, -88), Vector2(44, -58)]), STONE.darkened(0.12))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-24, 10), Vector2(-24, -44), Vector2(24, -44), Vector2(24, 10), Vector2(0, 15)]), Color("1f1b16"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(-18, 11), Vector2(-18, -38), Vector2(20, -38), Vector2(20, 11), Vector2(0, 14)]), STONE)
	for y: float in [-28.0, -14.0, 0.0]:
		draw_arc(Vector2(1, y), 5, 0, TAU * 0.8, 16, STONE.darkened(0.45), 2, true)
	for spot: Vector2 in [Vector2(-52, -52), Vector2(30, -86), Vector2(50, -20), Vector2(-20, -86)]:
		draw_circle(spot, 9, MOSS, true, -1, true)
		draw_line(spot, spot + Vector2(2, 24), MOSS, 3, true)
