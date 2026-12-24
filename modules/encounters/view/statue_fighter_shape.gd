@tool
class_name StatueFighterShape
extends Node2D
## Dibujo provisorio de una estatua de piedra en la pelea, mirando al explorador. Usa las mismas animaciones que los
## felinos, y por eso los mismos nombres.

const STONE := Color("877a66")
const LIGHT := Color("a89a82")
const SHADE := Color("5a4f41")
const HOLLOW := Color("1c1712")
const EYES := Color("ffb52e")
const EDGE := 3.0   # píxeles

@export_group("Pose")
## 0 = parada, 1 = agachada.
@export var crouch := 0.0:
	set(value):
		crouch = value
		queue_redraw()
## Cuánto levanta el puño para golpear.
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
## Cuánto ladea la cabeza.
@export var tail := 0.0:
	set(value):
		tail = value
		queue_redraw()


func _draw() -> void:
	var drop := 24 * crouch
	var lean := -16 * crouch
	_block(Rect2(-34 - 26 * stride, -58 + drop * 0.6, 28, 58 - drop * 0.6), STONE.darkened(0.12))
	_block(Rect2(8 + 26 * stride, -58 + drop * 0.6, 28, 58 - drop * 0.6), STONE.darkened(0.28))
	_block(Rect2(30 + lean, -122 + drop, 24, 62), STONE.darkened(0.3))
	var chest := Vector2(-40 + lean, -126 + drop)
	_block(Rect2(chest, Vector2(76, 72)), STONE)
	for i in 3:
		draw_rect(Rect2(chest + Vector2(14, 16 + i * 16), Vector2(42, 5)), SHADE)
	_draw_head(Vector2(-42 + lean * 1.5, -178 + drop + 4 * tail))
	# El puño va del costado del cuerpo a la altura de la cara del otro
	var fist := Vector2(-58, -72 + drop).lerp(Vector2(-96, -132 + drop), claw)
	var shoulder := chest + Vector2(2, 14)
	for i in 3:
		var place := shoulder.lerp(fist, i / 2.0)
		var wide := 22.0 + i * 5
		_block(Rect2(place - Vector2(wide, wide) / 2, Vector2(wide, wide)), LIGHT.darkened(0.12 - i * 0.04))


func _draw_head(corner: Vector2) -> void:
	_block(Rect2(corner + Vector2(2, -14), Vector2(18, 18)), STONE)
	_block(Rect2(corner + Vector2(42, -14), Vector2(18, 18)), STONE.darkened(0.2))
	_block(Rect2(corner, Vector2(62, 52)), LIGHT.darkened(0.06))
	for side: float in [8.0, 32.0]:
		draw_rect(Rect2(corner + Vector2(side, 12), Vector2(14, 11)), HOLLOW)
		draw_rect(Rect2(corner + Vector2(side + 2, 14), Vector2(9, 7)), EYES)
	draw_rect(Rect2(corner + Vector2(6, 32), Vector2(42, 8 + 9 * mouth)), HOLLOW)
	for i in 4:
		draw_rect(Rect2(corner + Vector2(10 + i * 10, 32), Vector2(5, 6)), LIGHT.lightened(0.2))


func _block(area: Rect2, color: Color) -> void:
	draw_rect(area.grow(EDGE), HOLLOW)
	draw_rect(area, color)
	draw_rect(Rect2(area.position, Vector2(area.size.x, 4)), color.lightened(0.25))
	draw_rect(Rect2(area.position + Vector2(area.size.x - 6, 4), Vector2(6, area.size.y - 4)), color.darkened(0.2))
