@tool
class_name ExplorerFighterShape
extends Node2D
## Dibujo provisorio del explorador en la pelea, de espaldas y mirando al animal. Las animaciones mueven estos datos.

const SKIN := Color("d9a077")
const SHIRT := Color("5ec8e5")
const PANTS := Color("7b6a4a")
const BOOTS := Color("4a3323")
const PACK := Color("9a6a3c")
const HAT := Color("cdb27a")
const SCARF := Color("d9503f")
const ROOT := Color("4c9a3a")
const SAP := Color("b6ff7a")
const ARM := 30.0   # cada mitad del brazo

## Hacia dónde apunta el brazo: 0 = adelante, negativo = arriba.
@export var arm := 1.1:
	set(value):
		arm = value
		queue_redraw()
## 0 = parado, 1 = agachado.
@export var crouch := 0.0:
	set(value):
		crouch = value
		queue_redraw()
## Cuánto se abre el paso.
@export var stride := 0.0:
	set(value):
		stride = value
		queue_redraw()

## Hasta dónde llegaron las raíces: 1 mano, 2 brazo, 3 cuello, 4 cara, 5 ojo.
@export_range(0, 5) var infection := 0:
	set(value):
		infection = value
		queue_redraw()


func _draw() -> void:
	var drop := Vector2(0, 38 * crouch)
	var hips := Vector2(0, -78) + drop
	var shoulders := Vector2(6 + 10 * crouch, -134) + drop
	var head := shoulders + Vector2(8, -34)
	var elbow := shoulders + Vector2(6, 6) + Vector2.from_angle(arm + 0.35) * ARM
	var hand := elbow + Vector2.from_angle(arm - 0.15) * ARM
	for is_ink: bool in [true, false]:
		var brush := InkBrush.new(self, is_ink)
		_draw_leg(brush, hips + Vector2(9, 0), 24 + stride * 30)
		_draw_leg(brush, hips + Vector2(-9, 0), -24 - stride * 30)
		brush.limb([hips + Vector2(0, -6), shoulders + Vector2(0, 8)], 42, SHIRT)
		brush.limb([shoulders + Vector2(-12, 14), hips + Vector2(-14, -14)], 34, PACK)
		brush.mark((shoulders + hips) / 2 + Vector2(-13, 2), Vector2(13, 9), PACK.darkened(0.25))
		brush.blob(head, Vector2(21, 23), SKIN)
		brush.limb([shoulders + Vector2(-8, -9), shoulders + Vector2(14, -8)], 11, SCARF)
		brush.blob(head + Vector2(1, -14), Vector2(38, 9), HAT, -0.08)
		brush.blob(head + Vector2(0, -23), Vector2(22, 15), HAT)
		brush.mark(head + Vector2(1, -16), Vector2(21, 4), SCARF, -0.08)
		brush.limb([shoulders + Vector2(6, 6), elbow], 17, SHIRT.darkened(0.12))
		brush.limb([elbow, hand], 13, SKIN if infection == 0 else SKIN.lerp(ROOT, 0.55))
	_draw_roots(shoulders, head, elbow, hand)
	# Lo que lleva en la mano va con la mano
	var held: Node2D = get_node_or_null("Hand")
	if held != null:
		held.position = hand
		held.rotation = arm


func _draw_roots(shoulders: Vector2, head: Vector2, elbow: Vector2, hand: Vector2) -> void:
	if infection >= 1:
		_draw_root(elbow, hand)
	if infection >= 2:
		_draw_root(shoulders + Vector2(4, 0), elbow)
	if infection >= 3:
		_draw_root(shoulders + Vector2(-14, 22), shoulders + Vector2(4, 0))
		_draw_root(shoulders + Vector2(4, 0), head + Vector2(6, 14))
	if infection >= 4:
		draw_circle(head + Vector2(9, 6), 11, ROOT, true, -1, true)
		_draw_root(head + Vector2(4, 14), head + Vector2(17, -5))
	if infection >= 5:
		draw_circle(head + Vector2(13, 0), 9, Color(SAP, 0.4), true, -1, true)
		draw_circle(head + Vector2(13, 0), 4.5, SAP, true, -1, true)


## Una raíz retorcida, con brotes a los costados.
func _draw_root(from: Vector2, to: Vector2) -> void:
	var side := (to - from).normalized().orthogonal()
	var path := PackedVector2Array([
		from, from.lerp(to, 0.3) + side * 5, from.lerp(to, 0.65) - side * 5, to])
	draw_polyline(path, ROOT.darkened(0.45), 7, true)
	draw_polyline(path, ROOT.lightened(0.15), 3.5, true)
	draw_line(path[1], path[1] + side * 9, ROOT.lightened(0.15), 3, true)
	draw_line(path[2], path[2] - side * 9, ROOT.lightened(0.15), 3, true)


func _draw_leg(brush: InkBrush, hip: Vector2, step: float) -> void:
	var foot := Vector2(step, -7)
	var knee := (hip + foot) / 2 + Vector2(8 + 16 * crouch, 0)
	brush.limb([hip, knee, foot], 21, PANTS)
	brush.limb([foot, foot + Vector2(12, 0)], 15, BOOTS)
