@tool
class_name StillSprite
extends Node2D
## El dibujo de algo quieto (un árbol, una carpa), apoyado en el piso. Si tiene varias imágenes, elige una según dónde
## está: siempre la misma para el mismo lugar.

const SIZE := 0.34   # píxeles del juego por cada uno del dibujo: el tamaño de los cuadraditos, el mismo que las personas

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
## Radio de la mancha donde se apoya, en metros. Con 0 no hace sombra.
@export var shadow_radius := 0.5
## Si la sombra es su silueta volcada. En algo ancho y chato queda rara: ahí, solo la mancha.
@export var casts_silhouette := true

var _shadow: CastShadow


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if Engine.is_editor_hint() or ShadowLayer.current == null or shadow_radius <= 0 or pictures.is_empty():
		return
	_shadow = ShadowLayer.current.cast(shadow_radius)
	_shadow.global_position = global_position
	if casts_silhouette:
		var picture := _picture()
		_shadow.show_picture(picture, _foot(picture), SIZE, _is_mirrored())


func _exit_tree() -> void:
	if is_instance_valid(_shadow):
		_shadow.queue_free()


func _draw() -> void:
	if pictures.is_empty():
		return
	var picture := _picture()
	draw_set_transform(Vector2.ZERO, 0, Vector2(-SIZE if _is_mirrored() else SIZE, SIZE))
	draw_texture(picture, -_foot(picture))


## Cuál de tantas toca en un lugar.
static func pick(place: Vector2i, count: int) -> int:
	return hash(place) % count


func _picture() -> Texture2D:
	return pictures[pick(Vector2i(global_position), pictures.size())]


func _is_mirrored() -> bool:
	return can_mirror and pick(Vector2i(global_position) + Vector2i.ONE, 2) == 1


# Dónde se apoya, en píxeles de la imagen
func _foot(picture: Texture2D) -> Vector2:
	return Vector2(picture.get_width() / 2.0, picture.get_height() - sink / SIZE)
