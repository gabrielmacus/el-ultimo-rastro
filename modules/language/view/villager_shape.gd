@tool
class_name VillagerShape
extends Node2D
## Dibujo provisorio de alguien de la tribu, de frente al explorador. Mira hacia la izquierda.

const SKIN := Color("a86f48")
const HAIR := Color("2b1d18")
const ARM := 27.0

@export var cloth := Color("c8553d")
@export var feathers := Color("5ec8e5")
## Hacia dónde apunta el brazo con el que habla: 0 = al explorador, positivo = arriba.
@export var arm := -1.2:
	set(value):
		arm = value
		queue_redraw()


func _draw() -> void:
	var hips := Vector2(0, -72)
	var shoulders := Vector2(-2, -126)
	var head := shoulders + Vector2(-5, -32)
	var elbow := shoulders + Vector2(-8, 8) + Vector2.from_angle(PI + arm * 0.6) * ARM
	var hand := elbow + Vector2.from_angle(PI + arm) * ARM
	for is_ink: bool in [true, false]:
		var brush := InkBrush.new(self, is_ink)
		for side: float in [12.0, -12.0]:
			brush.limb([hips + Vector2(side * 0.7, 0), Vector2(side, -7), Vector2(side - 8, -6)], 14, SKIN)
		brush.limb([shoulders + Vector2(12, 10), hips + Vector2(20, -8)], 13, SKIN)
		for i in 3:
			var root := head + Vector2(8 + i * 3, -14 + i * 6)
			brush.limb([root, root + Vector2(12 + i * 6, -22 + i * 6)], 7, feathers.darkened(i * 0.12))
		brush.limb([shoulders + Vector2(0, 8), hips], 36, SKIN)
		brush.limb([hips + Vector2(0, -6), hips + Vector2(0, 16)], 38, cloth)
		brush.blob(head + Vector2(5, -4), Vector2(23, 24), HAIR)
		brush.blob(head + Vector2(-2, 2), Vector2(18, 20), SKIN)
		brush.mark(head + Vector2(-11, 0), Vector2(2.5, 3.5), HAIR)
		brush.mark(head + Vector2(-10, 7), Vector2(7, 1.8), cloth)
		brush.limb([head + Vector2(-14, -13), head + Vector2(22, -9)], 6, cloth)
		brush.limb([shoulders + Vector2(-8, 8), elbow, hand], 13, SKIN)
