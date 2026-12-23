class_name CastShadow
extends Node2D
## La sombra de una cosa: la silueta de su propio dibujo, volcada sobre el piso desde donde se apoya.

const SHAPE: Shader = preload("res://shared/view/silhouette.gdshader")

const FAR := 100.0   # píxeles: más que esto no lo caminó, apareció ahí

static var _flat: ShaderMaterial   # la misma para todas

var _silhouette := Sprite2D.new()
var _reach := Vector2.ZERO
var _size := 1.0
var _slope := 0.0
var _base := Vector2.ZERO


func _init() -> void:
	if _flat == null:
		_flat = ShaderMaterial.new()
		_flat.shader = SHAPE
	_silhouette.material = _flat
	_silhouette.centered = false
	_silhouette.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_silhouette.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # cambia en cada cuadro, no con la física
	add_child(_silhouette)


## El dibujo quieto de una cosa. `foot` es el punto donde se apoya, en píxeles de la imagen.
func show_picture(picture: Texture2D, foot: Vector2, picture_size: float, is_mirrored: bool) -> void:
	_silhouette.texture = picture
	_silhouette.offset = -foot
	_silhouette.flip_h = is_mirrored
	_size = picture_size
	_lay()


## El cuadro que se está viendo de alguien que camina. `slope` es cuánto baja la línea donde pisa, hacia la derecha: un
## cuerpo largo visto en diagonal apoya las patas de adelante y las de atrás a distinta altura.
func follow(picture: Sprite2D, is_mirrored: bool, slope: float) -> void:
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
	_lay()


func stretch(reach: Vector2) -> void:
	_reach = reach
	_lay()


func move_to(place: Vector2) -> void:
	var is_far := position.distance_to(place) > FAR
	position = place
	if is_far:
		reset_physics_interpolation()


func _lay() -> void:
	_silhouette.transform = Transform2D(
		Vector2(1 + _slope * _reach.x, _slope * (1 - _reach.y)) * _size, Vector2(-_reach.x, _reach.y) * _size, _base)
