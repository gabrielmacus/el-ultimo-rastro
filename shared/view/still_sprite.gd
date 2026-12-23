@tool
class_name StillSprite
extends Node2D
## El dibujo de algo quieto (un árbol, una carpa), apoyado en el piso. Si tiene varias imágenes, elige una según dónde
## está: siempre la misma para el mismo lugar.

const SIZE := 0.34   # píxeles del juego por cada uno del dibujo: el tamaño de los cuadraditos, el mismo que las personas
const TALL := 45.0   # píxeles del juego: lo más bajo no llega a tapar a nadie
const CLEAR := 0.4   # cuánto se ve lo que deja ver a quien está detrás
const FADE := 0.25   # segundos
const BODY: Array[Vector2] = [Vector2(0, -14), Vector2(0, -34), Vector2(0, -54)]   # piernas, pecho y cabeza de quien pasa
const EDGE := 10.0   # píxeles: sale de atrás recién cuando se aleja esto, para que no parpadee

const GROUNDED: Shader = preload("res://shared/view/grounded.gdshader")

static var _on_ground: ShaderMaterial   # el mismo para todos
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

var is_clear := false   # si está dejando ver a alguien

var _shadow: CastShadow
var _fading: Tween


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if Engine.is_editor_hint() or pictures.is_empty():
		return
	var layer := ShadowLayer.under(self)
	if layer == null:
		return
	if _on_ground == null:
		_on_ground = ShaderMaterial.new()
		_on_ground.shader = GROUNDED
	if material == null:
		material = _on_ground
	if _picture().get_height() * SIZE - sink > TALL:
		add_to_group(SeeThrough.COVERS)
	if not has_shadow:
		return
	_shadow = layer.cast()
	set_notify_transform(true)
	_place_shadow()
	var picture := _picture()
	_shadow.show_picture(picture, _foot(picture), SIZE, _is_mirrored())


func _notification(what: int) -> void:
	if what in [NOTIFICATION_TRANSFORM_CHANGED, NOTIFICATION_VISIBILITY_CHANGED] and is_instance_valid(_shadow):
		_place_shadow()


func _exit_tree() -> void:
	if is_instance_valid(_shadow):
		_shadow.queue_free()


func _draw() -> void:
	if pictures.is_empty():
		return
	var picture := _picture()
	draw_set_transform(Vector2.ZERO, 0, Vector2(-SIZE if _is_mirrored() else SIZE, SIZE))
	draw_texture(picture, -_foot(picture))


## Si tapa a quien está parado ahí. Mira el dibujo de verdad: al lado de un tronco fino no tapa nada.
func hides(body: Vector2) -> bool:
	if body.y >= global_position.y or not is_visible_in_tree():
		return false
	var picture := _picture()
	var box := Rect2(-_foot(picture) * SIZE, picture.get_size() * SIZE)
	var from := body - global_position
	if is_clear:
		return BODY.any(func(part: Vector2) -> bool: return box.grow(EDGE).has_point(from + part))
	return BODY.any(func(part: Vector2) -> bool: return box.has_point(from + part) and _is_solid(picture, from + part))


## Se vuelve medio transparente, o vuelve a como era.
func let_see(is_hiding: bool) -> void:
	if is_hiding == is_clear:
		return
	is_clear = is_hiding
	if _fading != null:
		_fading.kill()
	_fading = create_tween()
	_fading.tween_property(self, "modulate:a", CLEAR if is_clear else 1.0, FADE)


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
	var pixel := Vector2i((place * Vector2(-1 if _is_mirrored() else 1, 1)) / SIZE + _foot(picture))
	return Rect2i(Vector2i.ZERO, bits.get_size()).has_point(pixel) and bits.get_bitv(pixel)


## Cuál de tantas toca en un lugar.
static func pick(place: Vector2i, count: int) -> int:
	return hash(place) % count


func _place_shadow() -> void:
	_shadow.move_to(global_position)
	_shadow.visible = is_visible_in_tree()


func _picture() -> Texture2D:
	return pictures[pick(Vector2i(global_position), pictures.size())]


func _is_mirrored() -> bool:
	return can_mirror and pick(Vector2i(global_position) + Vector2i.ONE, 2) == 1


# Dónde se apoya, en píxeles de la imagen
func _foot(picture: Texture2D) -> Vector2:
	var below := sink if sinks.is_empty() else sinks[pictures.find(picture)]
	return Vector2(picture.get_width() / 2.0, picture.get_height() - below / SIZE)
