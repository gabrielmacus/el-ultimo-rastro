@tool
class_name MotherRootShape
extends Node2D
## Dibujo provisorio de la raíz madre: raíces enormes que se cierran en un arco, con luz adentro.

const ROOT := Color("4c9a3a")
const SAP := Color("b6ff7a")


func _draw() -> void:
	draw_circle(Vector2(0, -44), 74, Color(SAP, 0.13), true, -1, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-30, 6), Vector2(-32, -46), Vector2(-16, -80), Vector2(16, -80), Vector2(32, -46), Vector2(30, 6)]),
		Color("12240f"))
	for glow in 4:
		draw_circle(Vector2(0, -36), 26 - glow * 6, Color(SAP, 0.22), true, -1, true)
	for side: float in [-1.0, 1.0]:
		for strand in 3:
			var out := strand * 13.0
			var root := PackedVector2Array([
				Vector2(side * (62 + out * 1.6), 12 - strand * 7), Vector2(side * (40 + out), -8 - strand * 4),
				Vector2(side * (34 + out * 0.8), -50), Vector2(side * (20 + out * 0.5), -86 - strand * 5),
				Vector2(-side * 14, -100 - strand * 7)])
			draw_polyline(root, ROOT.darkened(0.5), 17 - strand * 3, true)
			draw_polyline(root, ROOT.darkened(strand * 0.12), 11 - strand * 2, true)
		draw_circle(Vector2(side * 37, -28), 4, SAP, true, -1, true)
		draw_circle(Vector2(side * 30, -68), 3, SAP, true, -1, true)
