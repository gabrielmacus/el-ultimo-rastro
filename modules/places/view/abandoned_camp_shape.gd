@tool
class_name AbandonedCampShape
extends Node2D
## Dibujo provisorio de un campamento abandonado: una carpa rota, una mochila y una fogata fría.

const CLOTH := Color("b9a06a")


func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(-70, 0), Vector2(-34, -62), Vector2(-14, 10)]), CLOTH)
	draw_colored_polygon(PackedVector2Array([Vector2(-34, -62), Vector2(6, -56), Vector2(28, -4), Vector2(-14, 10)]), CLOTH.darkened(0.25))
	draw_colored_polygon(PackedVector2Array([Vector2(-48, 3), Vector2(-35, -36), Vector2(-26, 7)]), Color("2e2118"))
	draw_colored_polygon(PackedVector2Array([Vector2(-12, -46), Vector2(2, -50), Vector2(10, -22), Vector2(-2, -30)]), Color("2e2118"))
	draw_circle(Vector2(52, 6), 14, Color("4d4a45"), true, -1, true)
	draw_line(Vector2(42, 10), Vector2(62, 0), Color("231d18"), 5, true)
	draw_line(Vector2(43, 0), Vector2(61, 11), Color("231d18"), 5, true)
	draw_rect(Rect2(14, 4, 20, 17), Color("9a6a3c"))
	draw_rect(Rect2(14, 4, 20, 7), Color("7c532c"))
