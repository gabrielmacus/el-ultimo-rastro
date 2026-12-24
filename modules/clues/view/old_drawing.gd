class_name OldDrawing
extends Control
## El dibujo antiguo: una pirámide, lo que hay adentro y dónde está. Cada parte se aclara a medida que se la entiende.

const INK := Color("d9b26a")
const SAP := Color("b6ff7a")
const WATER := Color("7fc4e8")
const PAPER := Color("2b2418")
const STEPS := 5

var _clearness: Dictionary[ClueQuestion.Part, float] = {}


## Cuánto se ve una parte: 0 = nada, 1 = entera.
func show_part(part: ClueQuestion.Part, clearness: float) -> void:
	_clearness[part] = clearness
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	draw_rect(Rect2(Vector2.ZERO, size).grow(-6), Color(INK, 0.35), false, 2)
	# Pensado en 300 x 300
	draw_set_transform(size / 2, 0, Vector2.ONE * minf(size.x, size.y) / 300)
	_draw_place(_clearness.get(ClueQuestion.Part.PLACE, 0.0) as float)
	_draw_way(_clearness.get(ClueQuestion.Part.WAY, 0.0) as float)
	_draw_heart(_clearness.get(ClueQuestion.Part.HEART, 0.0) as float)


# El río, que baja y se mete en la tierra
func _draw_place(clearness: float) -> void:
	for line in 3:
		var river := PackedVector2Array()
		for i in 13:
			river.append(Vector2(-140 + i * 7 + line * 7, -110 + i * 13.0 - line * 5 + sin(i * 1.1) * 4))
		draw_polyline(river, Color(WATER, clearness), 3, true)
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(side * 140, 48), Vector2(side * 112, 48), Color(INK, clearness), 3, true)
	for tree: float in [104.0, 124.0]:
		draw_line(Vector2(tree, 46), Vector2(tree, 22), Color(INK, clearness), 3, true)
		draw_circle(Vector2(tree, 14), 11, Color(INK, clearness), false, 3, true)


# Los escalones, la puerta y la escalera que baja
func _draw_way(clearness: float) -> void:
	var outline := PackedVector2Array()
	for step in STEPS:
		outline.append(Vector2(-105 + step * 18, 48 - step * 26))
		outline.append(Vector2(-105 + step * 18, 22 - step * 26))
	for step in range(STEPS - 1, -1, -1):
		outline.append(Vector2(105 - step * 18, 22 - step * 26))
		outline.append(Vector2(105 - step * 18, 48 - step * 26))
	draw_polyline(outline, Color(INK, clearness), 4, true)
	draw_rect(Rect2(-14, 14, 28, 34), Color(INK, clearness), false, 3)
	var stairs := PackedVector2Array([Vector2(0, 48)])
	for step in 4:
		stairs.append(Vector2(step * 11, 58 + step * 9))
		stairs.append(Vector2((step + 1) * 11, 58 + step * 9))
	draw_polyline(stairs, Color(INK, clearness), 3, true)


# La flor encerrada, abajo de todo
func _draw_heart(clearness: float) -> void:
	var middle := Vector2(-22, 100)
	draw_arc(middle, 36, 0, TAU, 40, Color(INK, clearness), 3, true)
	for petal in 6:
		var out := Vector2.from_angle(TAU * petal / 6)
		draw_circle(middle + out * 13, 7, Color(SAP, clearness), false, 2, true)
		draw_line(middle + out * 22, middle + out.rotated(0.3) * 34, Color(SAP, clearness), 2, true)
	draw_circle(middle, 5, Color(SAP, clearness), true, -1, true)
