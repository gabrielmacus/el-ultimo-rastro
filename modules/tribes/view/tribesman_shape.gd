@tool
class_name TribesmanShape
extends Node2D
## Dibujo provisorio de alguien de una tribu en el mapa, mirando a la derecha. Se lo reconoce por la ropa y las plumas.

const SKIN := Color("a86f48")
const HAIR := Color("2b1d18")
const WOOD := Color("c9a46a")

@export var cloth := Color("c8553d")
@export var feathers := Color("5ec8e5")

var is_walking := false
var is_fighting := false

var _time := 0.0


func _process(delta: float) -> void:
	if is_walking or is_fighting:
		_time += delta
	queue_redraw()


func _draw() -> void:
	draw_colored_polygon(IsoProjection.circle_to_screen(0.33), Color(0, 0, 0, 0.3))
	var step := sin(_time * 10) * 5 if is_walking else 0.0
	var thrust := maxf(0, sin(_time * 9)) * 14 if is_fighting else 0.0
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(side * 4, -16), Vector2(side * (4 + step), -1), SKIN.darkened(0.15), 5)
	draw_line(Vector2(0, -34), Vector2(0, -18), SKIN, 13)
	draw_line(Vector2(0, -22), Vector2(0, -12), cloth, 15)
	draw_line(Vector2(-6, -32), Vector2(6, -22), cloth, 4)
	var hand := Vector2(11 + thrust, -25)
	draw_line(Vector2(3, -31), hand, SKIN, 5)
	if is_fighting:
		_draw_spear(hand - Vector2(20, -3), hand + Vector2(24, -4))
	else:
		_draw_spear(hand + Vector2(0, 24), hand - Vector2(0, 34))
	draw_circle(Vector2(0, -42), 9, HAIR)
	draw_circle(Vector2(2, -41), 7.5, SKIN)
	draw_line(Vector2(-8, -46), Vector2(9, -46), cloth, 3)
	for i in 3:
		draw_line(Vector2(-5, -47), Vector2(-9 - i * 5, -64 + i * 6), feathers, 4)


func _draw_spear(from: Vector2, to: Vector2) -> void:
	draw_line(from, to, WOOD, 3)
	var way := from.direction_to(to)
	draw_colored_polygon(PackedVector2Array([
		to + way * 9, to + way.orthogonal() * 4, to - way.orthogonal() * 4]), Color("d8dde0"))
