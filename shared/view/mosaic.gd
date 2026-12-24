class_name Mosaic
extends RefCounted
## Muchas formas de colores que se dibujan todas juntas, de una sola vez: de a una, cientos de formas le pesan mucho a un celular.
## Se ven en el orden en que se sumaron.

## Si las formas llevan imagen, qué parte de ella es toda blanca: de ahí salen las de un solo color.
var blank := Vector2.ZERO

var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _triangles := PackedInt32Array()
var _parts := PackedVector2Array()


## Una forma sin entrantes. `parts`: qué punto de la imagen va en cada esquina, de 0 a 1. `shades`: un color por esquina, encima del otro.
func polygon(corners: PackedVector2Array, color: Color, parts := PackedVector2Array(), shades := PackedColorArray()) -> void:
	var first := _points.size()
	for i in corners.size():
		_points.append(corners[i])
		_colors.append(color if shades.is_empty() else color * shades[i])
		_parts.append(blank if parts.is_empty() else parts[i])
	for i in range(2, corners.size()):
		_triangles.append_array([first, first + i - 1, first + i])


func rect(area: Rect2, color: Color) -> void:
	polygon([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)], color)


func line(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	var side := (to - from).orthogonal().normalized() * width / 2
	polygon([from + side, to + side, to - side, from - side], color)


func size() -> int:
	return _triangles.size() / 3


## Si alguna de las formas tapa ese punto.
func covers(place: Vector2) -> bool:
	for i in range(0, _triangles.size(), 3):
		if Geometry2D.point_is_inside_triangle(place, _points[_triangles[i]], _points[_triangles[i + 1]], _points[_triangles[i + 2]]):
			return true
	return false


## Adentro del `_draw` de `on`.
func draw(on: CanvasItem, picture: Texture2D = null) -> void:
	if not _triangles.is_empty():
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), _triangles, _points, _colors, _parts, [], [],
			picture.get_rid() if picture != null else RID())
