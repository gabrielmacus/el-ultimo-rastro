@tool
class_name TribesmanFighterShape
extends Node2D
## Dibujo provisorio de alguien de una tribu en la pelea, mirando al explorador. Usa las mismas animaciones que los
## felinos, y por eso los mismos nombres.

const SKIN := Color("a86f48")
const HAIR := Color("2b1d18")
const WOOD := Color("c9a46a")
const STEEL := Color("d8dde0")

@export var cloth := Color("c8553d")
@export var feathers := Color("5ec8e5")
@export_group("Pose")
## 0 = parado, 1 = agachado.
@export var crouch := 0.0:
	set(value):
		crouch = value
		queue_redraw()
## Cuánto levanta la lanza para golpear.
@export var claw := 0.0:
	set(value):
		claw = value
		queue_redraw()
## Cuánto abre la boca.
@export var mouth := 0.0:
	set(value):
		mouth = value
		queue_redraw()
## Cuánto abre el paso.
@export var stride := 0.0:
	set(value):
		stride = value
		queue_redraw()
## Hacia dónde van las plumas.
@export var tail := 0.0:
	set(value):
		tail = value
		queue_redraw()


func _draw() -> void:
	var drop := Vector2(0, 36 * crouch)
	var hips := Vector2(6, -86) + drop
	var shoulders := Vector2(-4 - 14 * crouch, -150) + drop
	var head := shoulders + Vector2(-8, -38)
	var hand := shoulders + Vector2(-34, 34).lerp(Vector2(-46, -20), claw)
	var way := Vector2(-0.35, -1).lerp(Vector2(-1, 0.12), claw).normalized()
	for is_ink: bool in [true, false]:
		var brush := InkBrush.new(self, is_ink)
		_draw_leg(brush, hips + Vector2(10, 0), Vector2(28 + 34 * stride, -8), SKIN.darkened(0.2))
		_draw_leg(brush, hips + Vector2(-8, 0), Vector2(-22 - 34 * stride, -8), SKIN)
		brush.limb([shoulders + Vector2(16, 10), hips + Vector2(30, -20)], 16, SKIN.darkened(0.2))
		for i in 3:
			var root := head + Vector2(12 + i * 4, -16 + i * 8)
			brush.limb([root, root + Vector2(18 + i * 8, -34 + i * 12 - 10 * tail)], 9, feathers.darkened(i * 0.12))
		brush.limb([shoulders + Vector2(0, 10), hips], 44, SKIN)
		brush.limb([hips + Vector2(0, -8), hips + Vector2(0, 20)], 46, cloth)
		brush.limb([shoulders + Vector2(16, -2), hips + Vector2(-16, -16)], 9, cloth)
		brush.blob(head + Vector2(7, -4), Vector2(28, 29), HAIR)
		brush.blob(head + Vector2(-2, 3), Vector2(22, 24), SKIN)
		brush.mark(head + Vector2(-12, -1), Vector2(3.5, 4.5), HAIR)
		brush.limb([head + Vector2(-20, 6), head + Vector2(-6, 8)], 4, cloth)
		brush.mark(head + Vector2(-13, 14), Vector2(7, 2 + 7 * mouth), Color("5a1a1a"))
		brush.limb([head + Vector2(-18, -16), head + Vector2(27, -11)], 8, cloth)
		brush.limb([hand - way * 62, hand + way * 78], 6, WOOD)
		brush.limb([hand + way * 80, hand + way * 100], 10, STEEL)
		brush.limb([shoulders + Vector2(-8, 10), (shoulders + hand) / 2 + Vector2(0, 14), hand], 16, SKIN)


func _draw_leg(brush: InkBrush, hip: Vector2, foot: Vector2, color: Color) -> void:
	brush.limb([hip, (hip + foot) / 2 + Vector2(-8 - 14 * crouch, 0), foot], 20, color)
	brush.limb([foot, foot + Vector2(-13, 1)], 14, color)
