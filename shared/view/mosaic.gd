class_name Mosaic
extends RefCounted
## Muchas formas de colores que se dibujan todas juntas, de una sola vez: de a una, cientos de formas le pesan mucho a un celular.
## Se ven en el orden en que se sumaron.

var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _triangles := PackedInt32Array()


## Una forma sin entrantes.
func polygon(corners: PackedVector2Array, color: Color) -> void:
	var first := _points.size()
	for corner in corners:
		_points.append(corner)
		_colors.append(color)
	for i in range(2, corners.size()):
		_triangles.append_array([first, first + i - 1, first + i])


func rect(area: Rect2, color: Color) -> void:
	polygon([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)], color)


func line(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	var side := (to - from).orthogonal().normalized() * width / 2
	polygon([from + side, to + side, to - side, from - side], color)


func size() -> int:
	return _triangles.size() / 3


## Adentro del `_draw` de `on`.
func draw(on: CanvasItem) -> void:
	if not _triangles.is_empty():
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), _triangles, _points, _colors)
