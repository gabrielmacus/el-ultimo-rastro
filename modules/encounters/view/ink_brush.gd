class_name InkBrush
extends RefCounted
## Dibuja formas redondeadas con contorno. Se usa en dos pasadas: primero la tinta, un poco más grande, y encima el
## color.

const INK := Color("16211c")
const THICKNESS := 3.5

var _canvas: CanvasItem
var _is_ink: bool


func _init(canvas: CanvasItem, is_ink: bool) -> void:
	_canvas = canvas
	_is_ink = is_ink


## Un trazo grueso con las puntas redondas: una pata, un brazo, una cola.
func limb(points: PackedVector2Array, width: float, color: Color) -> void:
	var thick := width + (THICKNESS * 2 if _is_ink else 0.0)
	_canvas.draw_polyline(points, _tone(color), thick, true)
	for point in points:
		_canvas.draw_circle(point, thick / 2, _tone(color), true, -1, true)


func blob(center: Vector2, radii: Vector2, color: Color, angle := 0.0) -> void:
	var grown := radii + (Vector2.ONE * THICKNESS if _is_ink else Vector2.ZERO)
	_canvas.draw_set_transform(center, angle, Vector2(1, grown.y / grown.x))
	_canvas.draw_circle(Vector2.ZERO, grown.x, _tone(color), true, -1, true)
	_canvas.draw_set_transform(Vector2.ZERO)


## Un detalle sin contorno: una mancha, un ojo.
func mark(center: Vector2, radii: Vector2, color: Color, angle := 0.0) -> void:
	if not _is_ink:
		blob(center, radii, color, angle)


func _tone(color: Color) -> Color:
	return INK if _is_ink else color
