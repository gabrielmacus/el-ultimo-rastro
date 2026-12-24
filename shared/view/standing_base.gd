class_name StandingBase
extends RefCounted
## Dónde y cómo toca el piso el dibujo de algo parado: sale de sus píxeles, no se escribe a mano. De ahí salen el punto donde se
## apoya y lo oscuro del piso alrededor, con la forma de su base.

const SOLID := 0.5        # desde qué transparencia hay algo
const RISES := 0.6        # cuánto puede subir el borde de una base al alejarse de su punto más bajo: vista de arriba, sube la mitad
const SLACK := 8.0        # píxeles de la imagen: lo desparejo del borde
const GAP := 6            # columnas vacías que no cortan la base
const THIN := 0.12        # lo menos que mide para atrás, en partes de su ancho: ni una lápida es una lámina
const REACH := 30.0       # hasta dónde llega lo oscuro, en píxeles de la imagen
const DARK := 0.72
const GRAIN := 8          # cada punto de lo oscuro ocupa tantos píxeles: va borroso, no hace falta más
const INK := Color(0.02, 0.02, 0.03)

static var _known: Dictionary[String, StandingBase] = {}

## El medio de la base, en píxeles de la imagen: ahí está parado.
var foot := Vector2.ZERO
## Su contorno en el piso.
var outline := PackedVector2Array()

var _shade: Texture2D
var _corner := Vector2.ZERO   # dónde empieza lo oscuro, contado desde el pie


static func of(picture: Texture2D) -> StandingBase:
	var name := picture.resource_path if picture.resource_path != "" else str(picture.get_instance_id())
	if not _known.has(name):
		_known[name] = StandingBase.new(image_of(picture))
	return _known[name]


## Lo oscuro del piso, para poner debajo de algo dibujado a ese tamaño.
static func shade_under(picture: Texture2D, size: float) -> Sprite2D:
	var base := of(picture)
	var sprite := Sprite2D.new()
	sprite.name = "Shade"
	sprite.texture = base._soften()
	sprite.centered = false
	sprite.offset = base._corner / GRAIN
	sprite.scale = Vector2.ONE * size * GRAIN
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.z_index = -1
	return sprite


## Los píxeles de una imagen. Sin pantalla hay que ir a buscarlos al archivo.
static func image_of(picture: Texture2D) -> Image:
	var image := picture.get_image()
	if (image == null or image.is_empty()) and FileAccess.file_exists(picture.resource_path):
		image = Image.load_from_file(ProjectSettings.globalize_path(picture.resource_path))
	return image


func _init(image: Image) -> void:
	if image == null or image.is_empty():
		return
	var lows := PackedFloat32Array()   # lo más bajo de cada columna, o -1
	lows.resize(image.get_width())
	var bottom := image.get_used_rect().end.y
	for x in lows.size():
		lows[x] = -1
		for y in range(bottom - 1, maxi(bottom - image.get_width(), 0) - 1, -1):
			if image.get_pixel(x, y).a > SOLID:
				lows[x] = y + 1
				break
	var lowest := -1.0
	for low in lows:
		lowest = maxf(lowest, low)
	var touching := range(lows.size()).filter(func(x: int) -> bool: return lows[x] >= lowest - 3)
	if touching.is_empty():
		return
	var middle := (touching[0] as int + touching[-1] as int) / 2.0
	var left := _edge(lows, middle, lowest, touching[0] as int, -1)
	var right := _edge(lows, middle, lowest, touching[-1] as int, 1)
	var front := PackedVector2Array()
	for i in 13:
		var x := roundi(lerpf(left, right, i / 12.0))
		if lows[x] >= 0 and _is_base(lows[x], x, middle, lowest):
			front.append(Vector2(x + 0.5, lows[x]))
	foot = Vector2((left + right + 1) / 2.0, minf((lows[left] + lows[right]) / 2, lowest - THIN * (right - left)))
	outline = front.duplicate()
	for i in range(front.size() - 1, -1, -1):   # atrás, lo mismo dado vuelta
		outline.append(foot * 2 - front[front.size() - 1 - i])


func _is_base(low: float, x: int, middle: float, lowest: float) -> bool:
	return low >= lowest - absf(x - middle) * RISES - SLACK


# Hasta qué columna sigue la base para ese lado
func _edge(lows: PackedFloat32Array, middle: float, lowest: float, from: int, side: int) -> int:
	var last := from
	var x := from
	while x + side >= 0 and x + side < lows.size() and absi(x + side - last) <= GAP:
		x += side
		if lows[x] >= 0 and _is_base(lows[x], x, middle, lowest):
			last = x
	return last


# De lejos, un piso visto de costado mide la mitad de alto que de ancho
func _soften() -> Texture2D:
	if _shade != null or outline.is_empty():
		return _shade
	var flat := Vector2(1, 2)
	var ground := PackedVector2Array()
	var area := Rect2(Vector2.ZERO, Vector2.ZERO)
	for point in outline:
		ground.append((point - foot) * flat)
		area = area.expand(point - foot)
	area = area.grow_individual(REACH + GRAIN, REACH / 2 + GRAIN, REACH + GRAIN, REACH / 2 + GRAIN)
	_corner = area.position
	var image := Image.create((ceili(area.size.x / GRAIN)), ceili(area.size.y / GRAIN), false, Image.FORMAT_RGBA8)
	for x in image.get_width():
		for y in image.get_height():
			var at := (area.position + (Vector2(x, y) + Vector2.ONE / 2) * GRAIN) * flat
			var far := 0.0
			if not Geometry2D.is_point_in_polygon(at, ground):
				far = INF
				for i in ground.size():
					far = minf(far, at.distance_to(Geometry2D.get_closest_point_to_segment(at, ground[i], ground[(i + 1) % ground.size()])))
			image.set_pixel(x, y, Color(INK, DARK * pow(clampf(1 - far / REACH, 0, 1), 1.5)))
	_shade = ImageTexture.create_from_image(image)
	return _shade
