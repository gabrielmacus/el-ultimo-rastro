class_name InfectionRoots
extends Node2D
## Las raíces de la infección sobre el cuerpo. Suben desde la mano: con cada nivel, un tramo más.

const ROOT := Color("3f8a30")
const EDGE := Color("173d14")
const SAP := Color("b6ff7a")
const POINTS: Array[Vector2] = [
	Vector2(10, -24), Vector2(3, -28), Vector2(9, -33), Vector2(0, -38), Vector2(6, -43), Vector2(-2, -48)]

var level := 0:
	set(value):
		level = value
		queue_redraw()


func _draw() -> void:
	# El borde oscuro las separa de la ropa
	for pass_color: Color in [EDGE, ROOT] as Array[Color]:
		var extra := 1.5 if pass_color == EDGE else 0.0
		for i in level:
			draw_line(POINTS[i], POINTS[i + 1], pass_color, 3 + extra * 2)
			draw_circle(POINTS[i + 1], 2.5 + extra, pass_color)
	if level == POINTS.size() - 1:
		draw_circle(Vector2(4, -45), 3.5, SAP)
