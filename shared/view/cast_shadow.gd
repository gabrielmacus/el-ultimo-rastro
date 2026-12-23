class_name CastShadow
extends Node2D
## La sombra de una cosa: la silueta de su propio dibujo, volcada sobre el piso, y una mancha donde se apoya.

const SHAPE: Shader = preload("res://shared/view/silhouette.gdshader")

static var _flat: ShaderMaterial   # la misma para todas

var _silhouette := Sprite2D.new()
var _contact: PackedVector2Array
var _reach := Vector2.ZERO
var _size := 1.0


func _init(contact_radius: float) -> void:
	_contact = IsoProjection.circle_to_screen(contact_radius)
	if _flat == null:
		_flat = ShaderMaterial.new()
		_flat.shader = SHAPE
	_silhouette.material = _flat
	_silhouette.centered = false
	_silhouette.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_silhouette)


func _draw() -> void:
	draw_colored_polygon(_contact, Color.WHITE)


## El dibujo quieto de una cosa. `foot` es el punto donde se apoya, en píxeles de la imagen.
func show_picture(texture: Texture2D, foot: Vector2, size: float, is_mirrored: bool) -> void:
	_silhouette.texture = texture
	_silhouette.offset = -foot
	_silhouette.flip_h = is_mirrored
	_resize(size)


## El cuadro que se está viendo de alguien que camina.
func follow(picture: Sprite2D, is_mirrored: bool) -> void:
	if _silhouette.texture != picture.texture:
		_silhouette.texture = picture.texture
		_silhouette.hframes = picture.hframes
		_silhouette.vframes = picture.vframes
		_silhouette.offset = picture.offset
		_resize(absf(picture.scale.x))
	_silhouette.frame = picture.frame
	_silhouette.flip_h = is_mirrored


## Queda solo la mancha de abajo.
func drop_silhouette() -> void:
	_silhouette.hide()


func stretch(reach: Vector2) -> void:
	_reach = reach
	_silhouette.transform = Transform2D(Vector2(_size, 0), Vector2(-reach.x, reach.y) * _size, Vector2.ZERO)


func _resize(size: float) -> void:
	_size = size
	stretch(_reach)
