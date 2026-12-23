@tool
class_name RuinShape
extends Node2D
## Dibujo provisorio de una ruina: un piso de piedra y columnas rotas alrededor de algo que brilla.

const STONE := Color("a59b7e")
const DARK := Color("756c55")


func _draw() -> void:
	draw_colored_polygon(IsoProjection.circle_to_screen(1.5), DARK)
	draw_colored_polygon(IsoProjection.circle_to_screen(1.35), STONE.darkened(0.12))
	draw_circle(Vector2(0, -14), 34, Color(0.8, 0.9, 1, 0.16), true, -1, true)
	_draw_column(Vector2(-1.2, 0), 46)
	_draw_column(Vector2(0, -1.2), 62)
	_draw_column(Vector2(0.9, -0.9), 26)


func _draw_column(place: Vector2, height: float) -> void:
	var foot := IsoProjection.to_screen(place)
	draw_rect(Rect2(foot.x - 8, foot.y - height, 16, height), STONE)
	draw_rect(Rect2(foot.x + 2, foot.y - height, 6, height), DARK)
	draw_colored_polygon(PackedVector2Array([
		foot + Vector2(-10, -height), foot + Vector2(-4, -height - 9), foot + Vector2(3, -height - 3),
		foot + Vector2(10, -height - 7), foot + Vector2(10, -height + 4), foot + Vector2(-10, -height + 4)]), STONE.lightened(0.1))
