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
const SOLIDS := &"ruin_solids"   # lo que no se atraviesa
const HUNG := &"ruin_hung"       # lo que cuelga de una pared; en `foot`, dónde toca el piso esa pared, y en `is_left`, cuál es
const HUNG_SHADE := Vector2(2, 4)   # píxeles que se corre la sombra de lo colgado
const LAID := &"ruin_laid"       # y lo que va chato en el piso
const FLOOR: Texture2D = preload(DIR + "ruin_floor.png")
const OVER: Texture2D = preload(DIR + "wall_top.png")
const FLOODED: Texture2D = preload(DIR + "flooded_floor.png")
const TOP := 128             # píxeles de la imagen que ocupa un metro de la parte de arriba de una pared
const TOPS := 4              # metros que tarda en repetirse
const WALLS: Array[Texture2D] = [preload(DIR + "wall_left.png"), preload(DIR + "wall_right.png")]

static var _pictures: Dictionary[String, Texture2D] = {}   # si nadie las guarda, se borran antes de verse
static var _walls: Texture2D


## Las dos caras de la pared, derechas, y lo de arriba, en una sola imagen, con una tira blanca para lo que va de un color.
static func walls() -> Texture2D:
	if _walls == null:
		var sheet := Image.create(TOP * TOPS + PAD * 2, (HIGH + PAD) * 2 + TOP * TOPS + PAD * 3, false, Image.FORMAT_RGBA8)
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
		var stones := OVER.get_image()
		if stones != null and not stones.is_empty():
			stones.clear_mipmaps()
			stones.convert(Image.FORMAT_RGBA8)
			for x: int in [PAD - TOP * TOPS, PAD, PAD + TOP * TOPS]:   # lo que sobra alrededor es para que no se vea la costura
				for y: int in [-TOP * TOPS, 0, TOP * TOPS]:
					var to := Vector2i(x, (HIGH + PAD) * 2 + PAD + y)
					var seen := Rect2i(to, stones.get_size()).intersection(Rect2i(0, (HIGH + PAD) * 2, TOP * TOPS + PAD * 2, TOP * TOPS + PAD * 2))
					if seen.has_area():
						sheet.blit_rect(stones, Rect2i(seen.position - to, seen.size), seen.position)
		sheet.generate_mipmaps()
		_walls = ImageTexture.create_from_image(sheet)
	return _walls


## Qué parte de esa imagen le toca a una celda: de arriba a la izquierda a abajo a la derecha, hasta ese alto en píxeles del juego.
static func wall_part(is_left: bool, along: int, tall: float, wide := 1.0) -> Rect2:
	var whole := walls().get_size()
	var high := minf(tall / SIZE, HIGH - 1)
	var bottom := HIGH - 0.5 + (0 if is_left else HIGH + PAD)
	return Rect2(Vector2(PAD + posmod(along, 3) * METRE, bottom - high) / whole, Vector2(METRE * wide, high) / whole)


## Y a una celda de la parte de arriba.
static func top_part(cell: Vector2i, size := Vector2.ONE) -> Rect2:
	var whole := walls().get_size()
	var from := Vector2(PAD, (HIGH + PAD) * 2 + PAD) + Vector2(posmod(cell.x, TOPS), posmod(cell.y, TOPS)) * TOP
	return Rect2(from / whole, size * TOP / whole)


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
	var sprite := put(on, picture(name), IsoProjection.to_screen(place))
	sprite.add_to_group(LAID)
	return sprite


## Contra una pared. `is_left`: la que corre a lo largo de x. `up`: del piso a su borde de abajo, en píxeles.
static func hang(on: Node2D, name: String, foot: Vector2, is_left: bool, up := 0.0) -> Sprite2D:
	var image := picture(name + ("_left" if is_left else "_right"))
	var tall := (image.get_height() - image.get_width() / 2.0) * SIZE
	return hung(put(on, image, IsoProjection.to_screen(foot) + Vector2.UP * (up + tall / 2)), foot, is_left)


## Colgado de una pared: le hace un poco de sombra a la piedra de atrás.
static func hung(sprite: Sprite2D, foot: Vector2, is_left: bool) -> Sprite2D:
	var shade := sprite.duplicate() as Sprite2D
	shade.name = "Shade"
	shade.transform = Transform2D(0, HUNG_SHADE / SIZE * Vector2(-1 if is_left else 1, 1))
	shade.self_modulate = Color(StandingBase.INK, 0.5)
	shade.z_index = 0
	shade.show_behind_parent = true
	sprite.add_child(shade)
	sprite.add_to_group(HUNG)
	return tie(sprite, foot, is_left)


## Lo que es la pared misma, como la rajada: solo dice cuál.
static func tie(sprite: Sprite2D, foot: Vector2, is_left: bool) -> Sprite2D:
	sprite.set_meta(&"foot", foot)
	sprite.set_meta(&"is_left", is_left)
	return sprite


## Pone algo en un lugar, en metros, y no deja atravesarlo. `base`: lo que ocupa en el piso, en píxeles.
static func solid(thing: Node2D, place: Vector2, base: PackedVector2Array) -> Node2D:
	thing.position = IsoProjection.to_screen(place)
	var body := StaticBody2D.new()
	body.name = "Body"
	body.add_to_group(SOLIDS)
	var shape := CollisionPolygon2D.new()
	shape.name = "Base"
	shape.polygon = base
	body.add_child(shape)
	thing.add_child(body)
	return thing


## La base de una piedra ancha y finita, puesta de frente. `half`: la mitad de su ancho, en píxeles.
static func slab_base(half: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 12:
		points.append(Vector2.from_angle(TAU * i / 12) * Vector2(half, 8))
	return points


## Parado en el piso de piedra, donde diga su dibujo.
static func stand(name: String) -> StillSprite:
	return stood([picture(name)], 0)


static func stood(pictures: Array[Texture2D], look: int) -> StillSprite:
	var thing := StillSprite.new()
	thing.pictures = pictures
	thing.look = look
	thing.is_on_stone = true
	return thing


static func put(on: Node2D, image: Texture2D, at: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = image
	sprite.scale = Vector2.ONE * SIZE
	sprite.position = at
	sprite.z_index = -2
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	on.add_child(sprite)
	return sprite
