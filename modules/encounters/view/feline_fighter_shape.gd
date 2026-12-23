@tool
class_name FelineFighterShape
extends Node2D
## Dibujo provisorio de un felino en la pelea, mirando al explorador. Las animaciones mueven estos datos.

@export var fur := Color(0.89, 0.62, 0.23)
@export var belly := Color(0.97, 0.87, 0.67)
@export var spots := Color(0.3, 0.18, 0.09)
@export var eyes := Color(0.8, 1, 0.35)
@export_group("Pose")
## 0 = parado, 1 = agazapado.
@export var crouch := 0.0:
	set(value):
		crouch = value
		queue_redraw()
## Cuánto levanta la garra de adelante.
@export var claw := 0.0:
	set(value):
		claw = value
		queue_redraw()
## Cuánto abre la boca.
@export var mouth := 0.0:
	set(value):
		mouth = value
		queue_redraw()
## Cuánto se abren las patas al correr o saltar.
@export var stride := 0.0:
	set(value):
		stride = value
		queue_redraw()
## Hacia dónde va la cola.
@export var tail := 0.0:
	set(value):
		tail = value
		queue_redraw()


func _draw() -> void:
	var drop := Vector2(0, 34 * crouch)
	var chest := Vector2(-58, -98) + drop
	var rump := Vector2(74, -100) + drop * 0.6
	var head := chest + Vector2(-54, -34 + 16 * crouch)
	for is_ink: bool in [true, false]:
		var brush := InkBrush.new(self, is_ink)
		var far := fur.darkened(0.28)
		_draw_leg(brush, chest + Vector2(16, 14), Vector2(-34 - 46 * stride, -8), far)
		_draw_leg(brush, rump + Vector2(-14, 14), Vector2(52 + 40 * stride, -8), far)
		var root := rump + Vector2(34, -14)
		brush.limb([
			root, root + Vector2(34, 6 + 14 * tail), root + Vector2(62, -14 + 6 * tail),
			root + Vector2(70, -46 - 18 * tail),
		], 13, fur)
		brush.blob((chest + rump) / 2 + Vector2(0, -2), Vector2(94, 38), fur, (rump - chest).angle())
		brush.blob(rump, Vector2(47, 45), fur)
		brush.blob(chest, Vector2(48, 47), fur)
		brush.mark(chest + Vector2(-14, 26), Vector2(26, 15), belly, 0.4)
		_draw_spots(brush, chest, rump)
		_draw_leg(brush, rump + Vector2(8, 16), Vector2(80 + 40 * stride, -8), fur)
		var paw := Vector2(-74 - 46 * stride, -8).lerp(chest + Vector2(-98, 14), claw)
		_draw_leg(brush, chest + Vector2(-6, 16), paw, fur)
		if claw > 0.2:
			for i in 3:
				brush.limb([paw + Vector2(-12, -8 + i * 8), paw + Vector2(-24, -5 + i * 8)], 3, Color.WHITE)
		_draw_head(brush, head)


func _draw_leg(brush: InkBrush, hip: Vector2, paw: Vector2, color: Color) -> void:
	brush.limb([hip, (hip + paw) / 2 + Vector2(9, 0), paw], 23, color)
	brush.limb([paw, paw + Vector2(-9, 0)], 17, color.lightened(0.12))


func _draw_head(brush: InkBrush, head: Vector2) -> void:
	for ear: Vector2 in [Vector2(-10, -34), Vector2(24, -30)] as Array[Vector2]:
		brush.blob(head + ear, Vector2(12, 13), fur.darkened(0.1))
		brush.mark(head + ear, Vector2(6, 7), spots)
	brush.blob(head + Vector2(-20, 22 + 15 * mouth), Vector2(20, 9), belly.darkened(0.1), -0.15 * mouth)
	brush.blob(head, Vector2(39, 35), fur)
	if mouth > 0.05:
		brush.mark(head + Vector2(-23, 18 + 8 * mouth), Vector2(17, 3 + 12 * mouth), Color("7a1f24"))
		for x: float in [-34, -14]:
			brush.mark(head + Vector2(x, 18 + 3 * mouth), Vector2(3, 3 + 6 * mouth), Color.WHITE)
	brush.blob(head + Vector2(-24, 9), Vector2(22, 14), belly)
	brush.mark(head + Vector2(-39, 1), Vector2(8, 6), spots)
	brush.mark(head + Vector2(-14, -11), Vector2(9, 6), InkBrush.INK, 0.35)
	brush.mark(head + Vector2(-14, -10), Vector2(6.5, 4), eyes, 0.35)
	brush.mark(head + Vector2(-15, -10), Vector2(1.8, 4), InkBrush.INK)
	for spot: Vector2 in [Vector2(6, -24), Vector2(18, -14), Vector2(24, 2), Vector2(12, 12), Vector2(-6, -26)] as Array[Vector2]:
		brush.mark(head + spot, Vector2(4, 3), spots)


# Manchas de jaguar: un anillo con el centro más oscuro que el pelo
func _draw_spots(brush: InkBrush, chest: Vector2, rump: Vector2) -> void:
	for spot: Vector2 in [
		Vector2(0.02, -24), Vector2(0.2, -10), Vector2(0.34, -26), Vector2(0.5, -9), Vector2(0.62, -27),
		Vector2(0.78, -12), Vector2(0.94, -28), Vector2(1.08, -6), Vector2(0.06, 2), Vector2(0.35, 9),
		Vector2(0.66, 9), Vector2(0.92, 8), Vector2(1.2, -22),
	] as Array[Vector2]:
		var place := chest.lerp(rump, spot.x) + Vector2(0, spot.y)
		brush.mark(place, Vector2(10, 8), spots, spot.x)
		brush.mark(place, Vector2(5.5, 4), fur.darkened(0.22), spot.x)
