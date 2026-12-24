class_name SoftThing
extends RefCounted
## Algo blando del mapa. Mientras hay alguien adentro se lo dibuja en dos partes, una detrás y otra delante de quien entró,
## y se inclina entero hacia donde va el que pasa; después vuelve a ser un solo dibujo.

const EASES := 14.0      # qué tan rápido siente a quien pasa: si no, arrancaría de golpe
const STIFF := 90.0      # el resorte que la trae de vuelta
const LOOSE := 5.0       # con esto va y viene dos veces antes de quedarse quieta
const MOST := 1.5        # cuántas veces lo de su ficha llega a inclinarse
const PUSHED := 6.0      # con cuánta fuerza la mueve un golpe
const RUNNING := 4.0     # metros por segundo: más despacio, la mueve menos
const ANKLE := 8.0       # píxeles del juego que tapa, por lo menos
const KNEE := 16.0       # y a lo sumo
const FULL := 8.0        # píxeles del juego detrás del tallo para que lo tape entera
const NEAR := 8.0        # píxeles del juego: desde antes de tocarla

var place: Vector2       # donde se apoya, en pantalla

var _source: CanvasItem   # como se ve cuando no hay nadie
var _picture: Texture2D
var _foot: Vector2
var _is_mirrored: bool
var _material: ShaderMaterial
var _back: Sprite2D      # nulo si no hay nadie
var _front: Sprite2D
var _bend: float         # cuánto se corre la punta, en píxeles del juego
var _pull := 0.0
var _lean := 0.0
var _swing := 0.0        # a cuánto se mueve la inclinación


func _init(source: CanvasItem, picture: Texture2D, foot: Vector2, is_mirrored: bool, material: ShaderMaterial, where: Vector2, bend: float) -> void:
	_source = source
	_picture = picture
	_foot = foot
	_is_mirrored = is_mirrored
	_material = material
	place = where
	_bend = bend / StillSprite.SIZE


## La mece el viento: esa parte de lo que se inclina al pasar.
func wave(wind: float) -> void:
	_material = StillSprite.in_the_wind(_material, _bend * wind)
	_source.set_meta(PaintedThings.SWAY, _bend * wind / _picture.get_height())
	if _source is StillSprite:
		(_source as StillSprite).wind = _bend * wind
	_source.material = _material


func is_gone() -> bool:
	return not is_instance_valid(_source) or _source.is_queued_for_deletion() or not _source.visible


## Si quien pisa ahí la toca. Lo de atrás de la planta es media altura: más lejos, ya está detrás de ella.
func touches(feet: Vector2) -> bool:
	var from := feet - place
	var size := _picture.get_size() * StillSprite.SIZE
	return absf(from.x) < size.x / 2 + NEAR and from.y > -minf(size.y * 0.5, 24) - NEAR and from.y < _cover() + 4


## Un empujón de una vez.
func push(force: float) -> void:
	_swing += force * _bend * PUSHED


## Un cuadro. `inside` son los que la tocan. Devuelve si todavía hay algo que mover.
func sway(inside: Array[WalkerSprite], layer: Node2D, delta: float, strength := 1.0) -> bool:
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
			pull += walker.push().x * _closeness(walker.feet_near(place)) * clampf(walker.speed / RUNNING, 0.5, 1.2)
		_back.global_position.y = minf(place.y, first.y - 1)
		_front.global_position.y = maxf(place.y, last.y + 1)
		# Parado detrás del tallo lo tapa entera; delante, solo le llega a los tobillos. En el medio, va de una cosa a la otra
		var behind := clampf((place.y - last.y) / FULL, 0, 1)
		var line := last.y - _cover() - behind * _picture.get_height() * StillSprite.SIZE
		_tell("line", (line - place.y) / StillSprite.SIZE + _foot.y)
	pull = clampf(pull, -1.2, 1.2) * strength * (-_bend if _is_mirrored else _bend)
	_pull = lerpf(_pull, pull, 1 - exp(-EASES * delta))
	_swing += ((_pull - _lean) * STIFF - _swing * LOOSE) * delta
	_lean += _swing * delta
	for part: Sprite2D in [_back, _front]:
		part.offset.y = -_foot.y + (place.y - part.global_position.y) / StillSprite.SIZE
	# Se acerca a su límite sin chocarlo: si no, al darse vuelta adentro se acostaría
	var most := maxf(_bend * strength * MOST, 0.01)
	_tell("lean", most * tanh(_lean / most))
	if _source is StillSprite:
		(_source as StillSprite).lean = most * tanh(_lean / most)
	if inside.is_empty() and absf(_lean) < 0.3 and absf(_pull) < 0.3 and absf(_swing) < 2:
		join()
		return false
	return true


# 1 en el medio y 0 donde la deja de tocar: así no salta al entrar ni al salir
func _closeness(feet: Vector2) -> float:
	var reach := _picture.get_width() * StillSprite.SIZE / 2 + NEAR
	return smoothstep(reach, 0, absf(feet.x - place.x))


## Vuelve a ser un solo dibujo.
func join() -> void:
	for part: Variant in [_back, _front]:
		if is_instance_valid(part):
			(part as Node).queue_free()
	_back = null
	_front = null
	if not is_gone():
		_source.self_modulate.a = 1
		if _source is StillSprite:
			(_source as StillSprite).lean = 0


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
	part.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # se acomoda en cada cuadro: interpolado, temblaba
	layer.add_child(part)
	part.global_position = place
	return part


func _tell(what: StringName, value: float) -> void:
	(_back.material as ShaderMaterial).set_shader_parameter(what, value)
	(_front.material as ShaderMaterial).set_shader_parameter(what, value)


func _cover() -> float:
	return clampf(_picture.get_height() * StillSprite.SIZE * 0.3, ANKLE, KNEE)
