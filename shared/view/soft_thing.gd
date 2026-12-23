class_name SoftThing
extends RefCounted
## Algo blando del mapa. Mientras hay alguien adentro se lo dibuja en dos partes, una detrás y otra delante de quien entró,
## y se aparta; después vuelve a ser un solo dibujo.

const OPEN := 13.0       # píxeles de la imagen que se separan las hojas de arriba
const LEAN := 9.0        # y lo que las lleva quien pasa
const STIFF := 130.0     # el resorte que las trae de vuelta
const LOOSE := 9.0       # cuánto tarda en quedarse quieto
const ANKLE := 8.0       # píxeles del juego que tapa, por lo menos
const KNEE := 16.0       # y a lo sumo
const NEAR := 8.0        # píxeles del juego: desde antes de tocarla

var place: Vector2       # donde se apoya, en pantalla

var _source: CanvasItem   # como se ve cuando no hay nadie
var _picture: Texture2D
var _foot: Vector2
var _is_mirrored: bool
var _material: ShaderMaterial
var _back: Sprite2D      # nulo si no hay nadie
var _front: Sprite2D
var _open := 0.0
var _lean := 0.0
var _swing := 0.0        # a cuánto se mueve la inclinación
var _at := 0.0           # por dónde entró, en píxeles de la imagen


func _init(source: CanvasItem, picture: Texture2D, foot: Vector2, is_mirrored: bool, material: ShaderMaterial, where: Vector2) -> void:
	_source = source
	_picture = picture
	_foot = foot
	_is_mirrored = is_mirrored
	_material = material
	place = where


func is_gone() -> bool:
	return not is_instance_valid(_source) or _source.is_queued_for_deletion()


## Si quien pisa ahí la toca. Lo de atrás de la planta es media altura: más lejos, ya está detrás de ella.
func touches(feet: Vector2) -> bool:
	var from := feet - place
	var size := _picture.get_size() * StillSprite.SIZE
	return absf(from.x) < size.x / 2 + NEAR and from.y > -minf(size.y * 0.5, 24) - NEAR and from.y < _cover() + 4


## Un cuadro. `inside` son los que la tocan. Devuelve si todavía hay algo que mover.
func sway(inside: Array[WalkerSprite], layer: Node2D, delta: float) -> bool:
	if _back == null:
		_split(layer)
	var pull := 0.0
	if not inside.is_empty():
		var first := inside[0].feet_near(place)
		var last := first
		for walker in inside:
			if walker.feet_near(place).y > last.y:
				last = walker.feet_near(place)
			first.y = minf(first.y, walker.feet().y)
			pull += walker.push().x * (-LEAN if _is_mirrored else LEAN)
		_at = (last.x - place.x) / StillSprite.SIZE * (-1 if _is_mirrored else 1) + _foot.x
		_back.global_position.y = minf(place.y, first.y - 1)
		_front.global_position.y = maxf(place.y, last.y + 1)
		# Más atrás de la planta, cada vez lo tapa más
		var line := last.y - _cover() - maxf(0, place.y - minf(_picture.get_height() * StillSprite.SIZE * 0.4, 16) - last.y) * 3
		_tell("line", (line - place.y) / StillSprite.SIZE + _foot.y)
	_open = move_toward(_open, 0.0 if inside.is_empty() else 1.0, delta * 6)
	_swing += ((pull - _lean) * STIFF - _swing * LOOSE) * delta
	_lean += _swing * delta
	for part: Sprite2D in [_back, _front]:
		part.offset.y = -_foot.y + (place.y - part.global_position.y) / StillSprite.SIZE
	_tell("open", _open * OPEN)
	_tell("lean", clampf(_lean, -13, 13))
	_tell("walker", _at)
	if inside.is_empty() and _open == 0 and absf(_lean) < 0.7 and absf(_swing) < 6:
		join()
		return false
	return true


## Vuelve a ser un solo dibujo.
func join() -> void:
	for part: Variant in [_back, _front]:
		if is_instance_valid(part):
			(part as Node).queue_free()
	_back = null
	_front = null
	if not is_gone():
		_source.self_modulate.a = 1


func _split(layer: Node2D) -> void:
	_back = _part(layer, false)
	_front = _part(layer, true)
	_source.self_modulate.a = 0


func _part(layer: Node2D, is_front: bool) -> Sprite2D:
	var part := Sprite2D.new()
	part.texture = _picture
	part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	part.centered = false
	part.material = _material.duplicate()
	(part.material as ShaderMaterial).set_shader_parameter("is_front", is_front)
	part.scale = Vector2(-1 if _is_mirrored else 1, 1) * StillSprite.SIZE
	part.offset = -_foot
	layer.add_child(part)
	part.global_position = place
	return part


func _tell(what: StringName, value: float) -> void:
	(_back.material as ShaderMaterial).set_shader_parameter(what, value)
	(_front.material as ShaderMaterial).set_shader_parameter(what, value)


func _cover() -> float:
	return clampf(_picture.get_height() * StillSprite.SIZE * 0.3, ANKLE, KNEE)
