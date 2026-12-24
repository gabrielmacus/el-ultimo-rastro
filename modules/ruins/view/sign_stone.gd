class_name SignStone
extends Node2D
## Una piedra parada con un signo de las tribus tallado. Puede tener al lado el dibujo de lo que nombra, o una palanca.

const WIDE := 34.0        # píxeles
const TALL := 46.0
const EDGE := 5.0
const GLYPH := 26.0
const FACE := Color("8b7d68")
const SIDE := Color("5f5444")
const RIM := Color("b5a68c")
const CARVED := Color("f0d9a0")
const WOOD := Color("7a4f2b")
const GRIP := Color("c99b5a")
const LIT := Color(1.0, 0.82, 0.55)   # la luz que la deja leer

var word: WordType
var shows_picture := false
var has_lever := false
var is_down := false:
	set(value):
		is_down = value
		queue_redraw()


func _ready() -> void:
	add_child(RuinView.glow(Vector2.UP * TALL / 2, 0.6, LIT, 1.5))


func _draw() -> void:
	var wide := WIDE + GLYPH + EDGE if shows_picture else WIDE
	var box := Rect2(-wide / 2, -TALL, wide, TALL)
	draw_rect(Rect2(box.position + Vector2(EDGE, 0), box.size), SIDE)
	draw_rect(box, FACE)
	draw_line(box.position, box.position + Vector2(wide, 0), RIM, 3)
	var corner := box.position + Vector2(EDGE - 1, EDGE)
	for stroke in word.strokes:
		var line := PackedVector2Array()
		for point in stroke:
			line.append(corner + point * GLYPH)
		draw_polyline(line, SIDE.darkened(0.4), 5)
		draw_polyline(line, CARVED, 2.5)
	if shows_picture:
		draw_texture_rect(word.meaning.picture, Rect2(corner + Vector2(GLYPH + EDGE, 0), Vector2.ONE * GLYPH), false)
	if has_lever:
		var hinge := Vector2(box.end.x + EDGE + 2, -14)
		var tip := hinge + (Vector2(11, 12) if is_down else Vector2(9, -22))
		draw_line(hinge, tip, WOOD.darkened(0.5), 7)
		draw_line(hinge, tip, WOOD, 4)
		draw_circle(tip, 4, GRIP)
		draw_circle(hinge, 5, SIDE.darkened(0.3))
