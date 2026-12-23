@tool
class_name BundleShape
extends Node2D
## Dibujo provisorio de un atado que se le cayó a alguien.


func _draw() -> void:
	draw_colored_polygon(IsoProjection.circle_to_screen(0.3), Color(0, 0, 0, 0.3))
	draw_circle(Vector2(0, -9), 12, Color("a9814f"))
	draw_circle(Vector2(0, -21), 5, Color("8a6238"))
	draw_line(Vector2(-7, -18), Vector2(7, -18), Color("5a3d22"), 3)
	for lean: float in [-6.0, 0.0, 6.0]:
		draw_line(Vector2(0, -22), Vector2(lean, -33), Color("dff2e0"), 3)
