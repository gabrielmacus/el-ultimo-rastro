class_name StoneWork
extends RefCounted
## Las imágenes de la ruina por dentro, y cómo se apoya cada una: en el piso, colgada de una pared o parada.

const DIR := "res://modules/ruins/view/pictures/"
const SIZE := StillSprite.SIZE
const METRE := 94           # píxeles de la imagen que ocupa un metro de pared, de costado
const LONG := 282           # largo de un tramo de pared, en la imagen
const HIGH := 287           # y su alto
const PAD := 8              # lo que se repite al lado de cada tramo, para que no se vea la costura
const FLOOR_METRE := 133.0  # píxeles de la imagen del piso que ocupa un metro
const FLOOR_SIDE := 512.0
const FLOOR: Texture2D = preload(DIR + "ruin_floor.png")
const FLOODED: Texture2D = preload(DIR + "flooded_floor.png")
const WALLS: Array[Texture2D] = [preload(DIR + "wall_left.png"), preload(DIR + "wall_right.png")]

static var _pictures: Dictionary[String, Texture2D] = {}   # si nadie las guarda, se borran antes de verse
static var _walls: Texture2D
static var _plain: CanvasItemMaterial


## Las dos caras de la pared, derechas y en una sola imagen, con un cuadrado blanco para lo que va de un color.
static func walls() -> Texture2D:
	if _walls == null:
		var sheet := Image.create(LONG + PAD * 2, (HIGH + PAD) * 2 + PAD, false, Image.FORMAT_RGBA8)
		sheet.fill(Color.WHITE)
		for face in WALLS.size():
			var picture := WALLS[face].get_image()
			if picture == null or picture.is_empty():
				continue   # sin pantalla no hay imagen
			picture.clear_mipmaps()
			picture.convert(Image.FORMAT_RGBA8)
			for x in LONG + PAD * 2:
				var from := posmod(x - PAD, LONG)
				var down := from / 2 if face == 0 else (LONG - 1 - from) / 2
				sheet.blit_rect(picture, Rect2i(from, down, 1, HIGH), Vector2i(x, face * (HIGH + PAD)))
		sheet.generate_mipmaps()
		_walls = ImageTexture.create_from_image(sheet)
	return _walls


## Qué parte de esa imagen le toca a una celda: de arriba a la izquierda a abajo a la derecha, hasta ese alto en píxeles del juego.
static func wall_part(is_left: bool, along: int, tall: float) -> Rect2:
	var whole := walls().get_size()
	var high := minf(tall / SIZE, HIGH - 1)
	var bottom := HIGH - 0.5 + (0 if is_left else HIGH + PAD)
	return Rect2(Vector2(PAD + posmod(along, 3) * METRE, bottom - high) / whole, Vector2(METRE, high) / whole)


## Dónde queda lo blanco.
static func blank() -> Vector2:
	return Vector2(0.5, 1.0 - 2.0 / walls().get_height())


## En qué parte de la imagen del piso cae un lugar, en metros.
static func floor_part(place: Vector2) -> Vector2:
	return place * FLOOR_METRE / FLOOR_SIDE


static func picture(name: String) -> Texture2D:
	if not _pictures.has(name):
		_pictures[name] = load(DIR + name + ".png")
	return _pictures[name]


## Chato, visto desde arriba, con el centro en ese lugar.
static func lay(on: Node2D, name: String, place: Vector2) -> Sprite2D:
	return put(on, picture(name), IsoProjection.to_screen(place))


## Contra una pared. `is_left`: la que corre a lo largo de x. `up`: del piso a su borde de abajo, en píxeles.
static func hang(on: Node2D, name: String, foot: Vector2, is_left: bool, up := 0.0) -> Sprite2D:
	var image := picture(name + ("_left" if is_left else "_right"))
	var tall := (image.get_height() - image.get_width() / 2.0) * SIZE
	return put(on, image, IsoProjection.to_screen(foot) + Vector2.UP * (up + tall / 2))


## Parado. `sink`: lo que asoma por debajo del punto donde está, en píxeles.
static func stand(name: String, sink: float) -> StillSprite:
	var thing := StillSprite.new()
	thing.pictures = [picture(name)]
	thing.look = 0
	thing.sink = sink
	thing.has_shadow = false
	thing.material = plain()   # sin el pasto de afuera al pie
	return thing


static func plain() -> CanvasItemMaterial:
	if _plain == null:
		_plain = CanvasItemMaterial.new()
	return _plain


static func put(on: Node2D, image: Texture2D, at: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = image
	sprite.scale = Vector2.ONE * SIZE
	sprite.position = at
	sprite.z_index = -2
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	on.add_child(sprite)
	return sprite
