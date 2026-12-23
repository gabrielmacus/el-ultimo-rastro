@tool
class_name PlantShape
extends Node2D
## Dibujo provisorio de una planta: un manojo de hojas con puntos de color (flores o frutas).

@export var leaves := Color("3f9a4a")
@export var dots := Color("e8e25a")
## Alto en píxeles.
@export var height := 22.0


func _draw() -> void:
	draw_colored_polygon(IsoProjection.circle_to_screen(height / 60), Color(0, 0, 0, 0.25))
	for lean: float in [-0.8, 0.8, -0.35, 0.35, 0.0] as Array[float]:
		var tip := Vector2(lean * height * 0.8, -height * (1 - absf(lean) * 0.4))
		var side := Vector2(height * 0.16, 0)
		draw_colored_polygon(PackedVector2Array([-side, tip, side]), leaves.lightened(absf(lean) * 0.2))
		draw_circle(tip, height * 0.13, dots)
