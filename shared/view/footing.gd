class_name Footing
extends RefCounted
## Dónde pisa cada cuadro de una hoja: su punto más bajo. De ahí nace la sombra, para que no quede despegada del pie.

const IN_AIR := 0.3   # al saltar, qué parte de lo que sube se ve como separación de la sombra

static var _known: Dictionary[String, Footing] = {}   # por su archivo: guardar la imagen no dejaría soltarla

## Lo que mide el primer cuadro de lado a lado, en píxeles de la hoja: visto de frente, su ancho.
var width := 0.0
## Lo que mide de alto ese cuadro.
var height := 0.0
## Lo que mide de lado a lado el primer cuadro de cada fila.
var lengths := PackedFloat32Array()

var _points := PackedVector2Array()   # por cuadro, en píxeles de su celda
var _grounds := PackedFloat32Array()  # por fila, lo más bajo que llega


static func of(texture: Texture2D, columns: int, rows: int) -> Footing:
	var name := texture.resource_path if texture.resource_path != "" else str(texture.get_instance_id())
	if not _known.has(name):
		_known[name] = Footing.new(texture.get_image(), columns, rows)
	return _known[name]


func _init(image: Image, columns: int, rows: int) -> void:
	if image == null or image.is_empty():
		return   # sin pantalla no hay imagen
	var cell := Vector2i(image.get_width() / columns, image.get_height() / rows)
	for row in rows:
		var first := image.get_region(Rect2i(Vector2i(0, row) * cell, cell)).get_used_rect().size
		lengths.append(first.x)
		if row == 0:
			width = first.x
			height = first.y
		var ground := 0.0
		for column in columns:
			var used := image.get_region(Rect2i(Vector2i(column, row) * cell, cell)).get_used_rect()
			var bottom := used.end.y
			var line := image.get_region(Rect2i(column * cell.x, row * cell.y + maxi(bottom - 4, 0), cell.x, 4)).get_used_rect()
			_points.append(Vector2(line.get_center().x, bottom))
			ground = maxf(ground, bottom)
		_grounds.append(ground)


## El punto donde pisa ese cuadro, o `usual` si no se sabe.
func point(frame: int, usual: Vector2) -> Vector2:
	return _points[frame] if frame < _points.size() else usual


## Cuánto más abajo que el pie queda la sombra: algo, solo si está en el aire.
func gap(frame: int) -> float:
	if frame >= _points.size():
		return 0
	return (_grounds[frame / (_points.size() / _grounds.size())] - _points[frame].y) * IN_AIR
