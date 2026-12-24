class_name PaintedThings
extends RefCounted
## Las plantas y las cosas quietas, ya apoyadas en el piso (con el pasto que les tapa la base y lo oscuro alrededor), todas en
## una sola imagen. Calcularlo en cada cuadro y cambiar de imagen con cada planta es lo que más le pesa a un celular: así se
## calcula una vez, y todas se dibujan juntas.

const PAINT: Shader = preload("res://shared/view/grounded_paint.gdshader")
const SWAYING: Shader = preload("res://shared/view/painted_thing.gdshader")
const SIZE := Vector2i(2048, 4096)
const MARGIN := 14      # el de grounded.gdshaderinc
const GAP := 4          # para que una no se mezcle con la de al lado
const SWAY := &"sway"   # cuánto la mece el viento, por cada píxel de alto
const MOST := 0.25      # y lo máximo que se puede guardar

static var texture: ImageTexture
static var material: ShaderMaterial

static var _image: Image
static var _places: Dictionary[Array, Rect2i] = {}   # lo que ya está pintado
static var _pending: Dictionary[Array, Rect2i] = {}
static var _waiting: Array[Dictionary] = []
static var _shelf := Vector2i.ZERO
static var _tall := 0


## Avisa dónde está pintado, ahora o cuando lo esté. Si no entra más nada, no avisa y se sigue viendo como estaba.
static func dress(thing: CanvasItem, picture: Texture2D, on_soil: bool, wear: Callable) -> void:
	var key: Array = [picture, on_soil, minf(float(thing.get_meta(SWAY, 0.0)), MOST) / MOST]
	if _places.has(key):
		wear.call(_places[key])
		return
	if not _pending.has(key):
		var place := _find_place(Vector2i(picture.get_size()) + Vector2i.ONE * MARGIN * 2)
		if place.size == Vector2i.ZERO:
			return
		if _pending.is_empty():
			_paint.call_deferred()
		_pending[key] = place
	_waiting.append({key = key, wear = wear})


static func _find_place(size: Vector2i) -> Rect2i:
	if _shelf.x + size.x >= SIZE.x:
		_shelf = Vector2i(0, _shelf.y + _tall + GAP)
		_tall = 0
	if size.x >= SIZE.x or _shelf.y + size.y > SIZE.y:
		return Rect2i()
	var place := Rect2i(_shelf, size)
	_shelf.x += size.x + GAP
	_tall = maxi(_tall, size.y)
	return place


static func _paint() -> void:
	var fresh := _pending.duplicate()
	var area := Rect2i()
	for place: Rect2i in fresh.values():
		area = place if area.size == Vector2i.ZERO else area.merge(place)
	var easel := SubViewport.new()
	easel.size = area.size
	easel.disable_3d = true
	easel.transparent_bg = true
	easel.gui_disable_input = true
	easel.render_target_update_mode = SubViewport.UPDATE_ONCE
	for key: Array in fresh:
		var thing := Sprite2D.new()
		thing.texture = key[0]
		thing.centered = false
		thing.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		thing.position = fresh[key].position - area.position + Vector2i.ONE * MARGIN
		var look := StillSprite.ground_material(key[1]).duplicate() as ShaderMaterial
		look.shader = PAINT
		thing.material = look
		easel.add_child(thing)
	(Engine.get_main_loop() as SceneTree).root.add_child(easel)
	await RenderingServer.frame_post_draw
	var painted := easel.get_texture().get_image()
	easel.queue_free()
	for key: Array in fresh:
		_pending.erase(key)
	if painted == null or painted.is_empty():
		_waiting.clear()   # sin pantalla no hay nada que ver
		return
	_places.merge(fresh)
	_keep(painted, area.position, fresh)
	var still_waiting: Array[Dictionary] = []
	for one in _waiting:
		if not _places.has(one.key):
			still_waiting.append(one)
		elif (one.wear as Callable).is_valid():
			(one.wear as Callable).call(_places[one.key])
	_waiting = still_waiting
	if not _pending.is_empty():
		_paint.call_deferred()


static func _keep(painted: Image, corner: Vector2i, fresh: Dictionary[Array, Rect2i]) -> void:
	painted.convert(Image.FORMAT_RGBA8)
	if _image == null:
		_image = Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	for place: Rect2i in fresh.values():
		_image.blit_rect(painted, Rect2i(place.position - corner, place.size), place.position)
	# Cuánto la mece el viento va en las dos esquinas de arriba, que son transparentes. Con otro color u otro material por
	# planta, no se podrían dibujar todas juntas
	for key: Array in _places:
		var place := _places[key]
		for x: int in [place.position.x, place.end.x]:
			_image.set_pixel(mini(x, SIZE.x - 1), place.position.y, Color(key[2], 0, 0, 0))
	var whole := _image.duplicate() as Image
	whole.generate_mipmaps()
	if texture == null:
		texture = ImageTexture.create_from_image(whole)
		material = ShaderMaterial.new()
		material.shader = SWAYING
		material.set_shader_parameter("most", MOST)
		material.set_shader_parameter("sheet", texture)
	else:
		texture.update(whole)
