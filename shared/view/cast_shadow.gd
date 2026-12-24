class_name CastShadow
extends Node2D
## La sombra de una cosa: la silueta de su propio dibujo, volcada sobre el piso desde donde se apoya.

const SHAPE: Shader = preload("res://shared/view/silhouette.gdshader")

const SIDES := 10
const THICK := 0.2    # cuánto queda, por lo menos, de la sombra que se aplasta cuando el sol viene a lo largo del cuerpo
const BACK := 0.7    # a qué parte de su alto un cuerpo tiene ya todo su ancho
const FAR := 100.0   # píxeles: más que esto no lo caminó, apareció ahí

static var _flat: ShaderMaterial   # la misma para todas
static var _turns: Dictionary[int, int] = {}   # en qué orden va cada imagen

var _silhouette := Sprite2D.new()
var _sides: Array[Sprite2D] = []   # la misma, corrida a lo ancho: un cuerpo no es una lámina
var _reach := Vector2.ZERO
var _size := 1.0
var _slope := 0.0
var _base := Vector2.ZERO
var _across := Vector2.ZERO
var _tall := 1.0   # píxeles de la imagen


func _init() -> void:
	if _flat == null:
		_flat = ShaderMaterial.new()
		_flat.shader = SHAPE
	_silhouette.material = _flat
	_silhouette.centered = false
	_silhouette.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_silhouette.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # cambia en cada cuadro, no con la física
	add_child(_silhouette)


# Todas son del mismo color, así que da igual cuál va encima: las de la misma imagen, seguidas, se dibujan de una sola vez
func _join(picture: Texture2D) -> void:
	var key := picture.get_rid().get_id()
	if not _turns.has(key):
		_turns[key] = _turns.size() % RenderingServer.CANVAS_ITEM_Z_MAX
	z_index = _turns[key]


## El dibujo quieto de una cosa. `foot` es el punto donde se apoya, en píxeles de la imagen.
func show_picture(picture: Texture2D, foot: Vector2, picture_size: float, is_mirrored: bool) -> void:
	_join(picture)
	_silhouette.texture = picture
	_silhouette.offset = -foot
	_silhouette.flip_h = is_mirrored
	_size = picture_size
	_lay()


## El cuadro que se está viendo de alguien que camina. `slope` es cuánto baja la línea donde pisa, hacia la derecha: un
## cuerpo largo visto en diagonal apoya las patas de adelante y las de atrás a distinta altura. `across` va de un costado del
## cuerpo al otro, en el piso: si el sol viene de adelante o de atrás, la sombra tiene ese ancho y no queda una raya.
## Se abre desde el pie: las patas no lo tienen, el lomo sí.
func follow(picture: Sprite2D, is_mirrored: bool, slope: float, across := Vector2.ZERO) -> void:
	if _silhouette.texture != picture.texture:
		_join(picture.texture)
	_silhouette.texture = picture.texture
	_silhouette.hframes = picture.hframes
	_silhouette.vframes = picture.vframes
	_silhouette.frame = picture.frame
	_silhouette.flip_h = is_mirrored
	var footing := Footing.of(picture.texture, picture.hframes, picture.vframes)
	var foot := footing.point(picture.frame, -picture.offset)
	_silhouette.offset = -foot
	_size = absf(picture.scale.x)
	_slope = slope
	_base = (foot + picture.offset + Vector2(0, footing.gap(picture.frame))) * _size
	_across = across
	_tall = maxf(footing.height, 1)
	_lay()


func stretch(reach: Vector2) -> void:
	if reach == _reach:
		return
	_reach = reach
	_lay()


func move_to(place: Vector2) -> void:
	var is_far := position.distance_to(place) > FAR
	position = place
	if is_far:
		reset_physics_interpolation()


func _lay() -> void:
	var slope := _slope
	var thick := _reach.y + slope * _reach.x
	if absf(_reach.x) > 0.05 and _slope != 0 and (thick < THICK if _reach.y > 0 else thick > -THICK):
		slope = (THICK * (1 if _reach.y > 0 else -1) - _reach.y) / _reach.x   # que no quede una raya
	_silhouette.transform = Transform2D(
		Vector2(1 + slope * _reach.x, slope * (1 - _reach.y)) * _size, Vector2(-_reach.x, _reach.y) * _size, _base)
	if _across == Vector2.ZERO and _sides.is_empty():
		return
	while _sides.size() < SIDES:
		_sides.append(_silhouette.duplicate() as Sprite2D)
		add_child(_sides[-1])
	for i in SIDES:
		var side := _sides[i]
		side.texture = _silhouette.texture
		side.hframes = _silhouette.hframes
		side.vframes = _silhouette.vframes
		side.frame = _silhouette.frame
		side.flip_h = _silhouette.flip_h
		side.offset = _silhouette.offset
		side.transform = _silhouette.transform
		side.transform.y -= (_across * (i if i < SIDES / 2 else i + 1) / SIDES - _across / 2) / (_tall * BACK)
