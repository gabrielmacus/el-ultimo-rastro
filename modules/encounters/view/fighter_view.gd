class_name FighterView
extends Node2D
## Alguien en la escena de pelea. Sabe reproducir sus animaciones por nombre, no qué significan. Para poner sprites
## se cambia el dibujo y las animaciones de su escena; los nombres quedan iguales.

const HIT := &"hit"   # marca de la animación: el momento en que llega el golpe
const READY := "_ready"
const COUNTERED := "_countered"

## Cuánto baja o sube el piso por cada paso hacia el otro: la sombra va por ahí, aunque salte.
var ground_slope := 0.0

var _pose: StringName = &"idle"
var _acting: StringName

@onready var _body: Node2D = $Body
@onready var _shadow: Node2D = $Shadow
@onready var _props: Node2D = $Props
@onready var _player: AnimationPlayer = $Animations


func _ready() -> void:
	# Después de la animación, para que la sombra no quede un cuadro atrás
	process_priority = 1
	_player.play(_pose)


func _process(_delta: float) -> void:
	_shadow.position = Vector2(_body.position.x, _body.position.x * ground_slope)


## Cómo espera mientras no actúa.
func take_pose(pose: StringName) -> void:
	await settle()
	_pose = pose if _player.has_animation(pose) else &"idle"
	_player.play(_pose, 0.2)


## Vuelve cuando llega el golpe; la animación termina sola.
func act(animation: StringName, color := Color.WHITE) -> void:
	await settle()
	_props.modulate = color
	z_index = 1
	_start(animation)
	_player.queue(_pose)
	await get_tree().create_timer(time_to_hit(animation)).timeout


## Cuánto tarda en llegar el golpe de una animación, en segundos.
func time_to_hit(animation: StringName) -> float:
	var clip := _player.get_animation(animation)
	return clip.get_marker_time(HIT) if clip.has_marker(HIT) else clip.length


## La última: se queda como termina.
func leave(animation: StringName) -> void:
	await settle()
	_start(animation)
	await settle()


## Espera a que termine lo que está haciendo.
func settle() -> void:
	while _acting != &"" and _player.current_animation == _acting:
		await get_tree().process_frame
	z_index = 0


func body_position() -> Vector2:
	return _body.global_position


func _start(animation: StringName) -> void:
	_acting = animation
	_player.clear_queue()
	_player.play(animation, 0.1)
