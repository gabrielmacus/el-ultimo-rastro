@tool
class_name StillSprite
extends Node2D
## El dibujo de algo quieto (un árbol, una carpa), apoyado en el piso. Si tiene varias imágenes, elige una según dónde
## está: siempre la misma para el mismo lugar.

const SIZE := 0.34   # píxeles del juego por cada uno del dibujo: el tamaño de los cuadraditos, el mismo que las personas
const TALL := 45.0   # píxeles del juego: lo más bajo no llega a tapar a nadie
const CLEAR := 0.4   # cuánto se ve lo que deja ver a quien está detrás; si son varios, menos cada uno
const FADE := 0.25   # segundos
# Piernas, pecho y cabeza de quien pasa, y los costados: entre dos lianas el centro puede quedar libre
const BODY: Array[Vector2] = [Vector2(0, -14), Vector2(0, -34), Vector2(0, -54), Vector2(-9, -26), Vector2(9, -26), Vector2(-8, -44), Vector2(8, -44)]
const EDGE := 10.0   # píxeles: sale de atrás recién cuando se aleja esto, para que no parpadee

const GROUNDED: Shader = preload("res://shared/view/grounded.gdshader")

const SOIL := Color(0.4, 0.29, 0.19)

static var _on_grass: ShaderMaterial   # los mismos para todos
static var _on_soil: ShaderMaterial
static var _bare: CanvasItemMaterial
static var _windy: Dictionary[Array, ShaderMaterial] = {}
static var _solids: Dictionary[Texture2D, BitMap] = {}   # qué parte de cada imagen tapa

@export var pictures: Array[Texture2D] = []:
	set(value):
		pictures = value
		queue_redraw()
## Si también se puede ver espejado.
@export var can_mirror := false
## Cuántos píxeles del juego quedan más abajo del punto donde está parado.
@export var sink := 5.0:
	set(value):
		sink = value
		queue_redraw()
## Si cada imagen se apoya distinto: una por imagen, en lugar de `Sink`.
@export var sinks := PackedFloat32Array()
## Algo chato, como un piso de piedra, no hace sombra.
@export var has_shadow := true

## Si está sobre tierra: lo que le tapa la base es tierra suelta y no pasto.
var is_on_soil := false
## Si está sobre piedra lisa: no lo tapa nada. Dónde se apoya sale de su dibujo (`StandingBase`), y oscurece el piso ahí.
var is_on_stone := false
## Qué dibujo le toca y si va espejado. Si no se lo dicen (-1), sale del lugar donde está.
var look := -1
var is_mirrored := false
## Cuánto la mece el viento, en la punta.
var wind := 0.0
## Cuánto está inclinado porque alguien lo atraviesa.
var lean := 0.0
var is_clear := false   # si está dejando ver a alguien

var _painted: Rect2   # dónde está en PaintedThings; vacío si todavía no
var _worn: Texture2D
var _shadow: CastShadow
var _covers := 0
var _fading: Tween


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if Engine.is_editor_hint() or pictures.is_empty():
		return
	if is_on_stone:
		material = bare_material()
		add_child(StandingBase.shade_under(picture_now(), SIZE))
	var layer := ShadowLayer.under(self)
	if layer == null:
		return
	if material == null:
		material = ground_material(is_on_soil)
		_worn = picture_now()
		_dress.call_deferred()   # después de saber si la mece el viento
	if z_index >= 0 and picture_now().get_height() * SIZE - sink > TALL:
		add_to_group(SeeThrough.COVERS)
	if not has_shadow:
		return
	_shadow = layer.cast_still(global_position)
	set_notify_transform(true)
	_place_shadow()
	var picture := picture_now()
	_shadow.show_picture(picture, foot_now(), SIZE, is_mirrored_now())


func _notification(what: int) -> void:
	if what in [NOTIFICATION_TRANSFORM_CHANGED, NOTIFICATION_VISIBILITY_CHANGED] and is_instance_valid(_shadow):
		_place_shadow()


func _exit_tree() -> void:
	if is_instance_valid(_shadow):
		_shadow.queue_free()


func _draw() -> void:
	if pictures.is_empty():
		return
	var picture := picture_now()
	draw_set_transform(Vector2.ZERO, 0, Vector2(-SIZE if is_mirrored_now() else SIZE, SIZE))
	if _painted.has_area() and picture == _worn:
		draw_texture_rect_region(PaintedThings.texture, Rect2(-foot_now() - Vector2.ONE * PaintedThings.MARGIN, _painted.size), _painted)
	else:
		draw_texture(picture, -foot_now())


func _dress() -> void:
	PaintedThings.dress(self, _worn, is_on_soil, _wear)


func _wear(place: Rect2i) -> void:
	_painted = place
	material = PaintedThings.material
	queue_redraw()


## Con qué se dibuja algo apoyado en el piso.
static func ground_material(on_soil: bool) -> ShaderMaterial:
	if _on_grass == null:
		_on_grass = ShaderMaterial.new()
		_on_grass.shader = GROUNDED
		_on_soil = _on_grass.duplicate() as ShaderMaterial
		_on_soil.set_shader_parameter("cover", SOIL)
		_on_soil.set_shader_parameter("tallest", 7.0)
		_on_soil.set_shader_parameter("clump", 5.0)
	return _on_soil if on_soil else _on_grass


static func bare_material() -> CanvasItemMaterial:
	if _bare == null:
		_bare = CanvasItemMaterial.new()
	return _bare


## El mismo material, mecido por el viento. Las que se mecen igual lo comparten.
static func in_the_wind(still: ShaderMaterial, wind: float) -> ShaderMaterial:
	var key := [still, wind]
	if not _windy.has(key):
		_windy[key] = still.duplicate()
		_windy[key].set_shader_parameter("wind", wind)
	return _windy[key]


## Si tapa a quien está parado ahí. Mira el dibujo de verdad: al lado de un tronco fino no tapa nada.
func hides(body: Vector2) -> bool:
	if body.y >= global_position.y or not is_visible_in_tree():
		return false
	var picture := picture_now()
	var box := Rect2(-foot_now() * SIZE, picture.get_size() * SIZE)
	var from := body - global_position
	if is_clear:
		return BODY.any(func(part: Vector2) -> bool: return box.grow(EDGE).has_point(from + part))
	return BODY.any(func(part: Vector2) -> bool: return box.has_point(from + part) and _is_solid(picture, from + part))


## Se vuelve medio transparente, o vuelve a como era.
## `covers` es cuántos tapan a la vez a la misma persona, contándolo; 0 si no tapa a nadie.
func let_see(covers: int) -> void:
	if covers == _covers:
		return
	_covers = covers
	is_clear = covers > 0
	if _fading != null:
		_fading.kill()
	_fading = create_tween()
	_fading.tween_property(self, "modulate:a", 1.0 - pow(1.0 - CLEAR, 1.0 / covers) if is_clear else 1.0, FADE)


# Si en ese lugar, contado desde donde se apoya, la imagen tiene algo pintado
func _is_solid(picture: Texture2D, place: Vector2) -> bool:
	if not _solids.has(picture):
		var solid := BitMap.new()
		var image := picture.get_image()
		if image != null and not image.is_empty():
			solid.create_from_image_alpha(image)
		_solids[picture] = solid
	var bits := _solids[picture]
	if bits.get_size() == Vector2i.ZERO:
		return true   # sin pantalla no hay imagen
	var pixel := Vector2i((place * Vector2(-1 if is_mirrored_now() else 1, 1)) / SIZE + foot_now())
	return Rect2i(Vector2i.ZERO, bits.get_size()).has_point(pixel) and bits.get_bitv(pixel)


## Lo mismo que dibuja, para apartarlo cuando alguien lo atraviesa.
func as_soft(bend: float) -> SoftThing:
	var picture := picture_now()
	return SoftThing.new(self, picture, foot_now(), is_mirrored_now(), ground_material(is_on_soil), global_position, bend)


## Cuál de tantas toca en un lugar.
static func pick(place: Vector2i, count: int) -> int:
	return hash(place) % count


func _place_shadow() -> void:
	_shadow.move_to(global_position)
	_shadow.visible = is_visible_in_tree()


func picture_now() -> Texture2D:
	return pictures[look if look >= 0 else pick(Vector2i(global_position), pictures.size())]


func is_mirrored_now() -> bool:
	return is_mirrored if look >= 0 else can_mirror and pick(Vector2i(global_position) + Vector2i.ONE, 2) == 1


# Dónde se apoya, en píxeles de la imagen
func foot_now() -> Vector2:
	var picture := picture_now()
	if is_on_stone:
		return StandingBase.of(picture).foot
	var below := sink if sinks.is_empty() else sinks[pictures.find(picture)]
	return Vector2(picture.get_width() / 2.0, picture.get_height() - below / SIZE)
