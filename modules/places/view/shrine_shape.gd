@tool
class_name ShrineShape
extends Node2D
## Dibujo provisorio de un santuario de la planta: un altar envuelto en raíces que brillan.

const STONE := Color("8d8670")
const ROOT := Color("4c9a3a")
const SAP := Color("b6ff7a")


func _draw() -> void:
	draw_circle(Vector2(0, -34), 58, Color(SAP, 0.14), true, -1, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-42, 0), Vector2(-34, -34), Vector2(34, -34), Vector2(42, 0), Vector2(0, 14)]), STONE)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-44, -34), Vector2(0, -48), Vector2(44, -34), Vector2(0, -22)]), STONE.lightened(0.15))
	for lean: float in [-1.0, -0.45, 0.35, 0.9]:
		var root := PackedVector2Array([
			Vector2(lean * 62, 8), Vector2(lean * 46, -18), Vector2(lean * 30, -34), Vector2(lean * 8, -52), Vector2(0, -78)])
		draw_polyline(root, ROOT.darkened(0.4), 9, true)
		draw_polyline(root, ROOT, 5, true)
	draw_circle(Vector2(0, -80), 15, ROOT.darkened(0.3), true, -1, true)
	draw_circle(Vector2(0, -80), 10, SAP, true, -1, true)
	draw_circle(Vector2(0, -80), 4, Color("17330f"), true, -1, true)
