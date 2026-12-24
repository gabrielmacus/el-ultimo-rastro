class_name FighterView
extends Node2D
## Alguien en la escena de pelea. Sabe reproducir sus animaciones por nombre, no qué significan. Para poner sprites
## se cambia el dibujo y las animaciones de su escena; los nombres quedan iguales.

const HIT := &"hit"   # marca de la animación: el momento en que llega el golpe
const READY := "_ready"
const COUNTERED := "_countered"
const STEP_TIME := 0.22   # segundos

## Cuánto baja o sube el piso por cada paso hacia el otro: la sombra va por ahí, aunque salte.
var ground_slope := 0.0
## Contra quién va lo que está por hacer.
var rival: FighterView
## Si el otro lo espera firme: aunque le ganen de mano, llega hasta él.
var is_awaited := false
## Lo que tiene en la mano para lo que está por hacer. El dibujado puede tener su versión, como "shoot_blowgun".
## Lo que se ve sin filo cuando lo tiene en la mano.
var blunt: Array[StringName] = []
var holding: StringName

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


## El golpe que lo tumba. El dibujado cae ahí mismo; el provisorio recién con `leave`.
func act_last(color := Color.WHITE) -> void:
	await act(&"hurt", color)


## Espera a que termine lo que está haciendo.
func settle() -> void:
	while _acting != &"" and _player.current_animation == _acting:
		await get_tree().process_frame
	z_index = 0


## Cuánto tarda en cambiar de lugar.
func step_time(_distance: float) -> float:
	return STEP_TIME


## Dónde está parado en la pantalla, para ir hasta él. Lo que venga lo espera ahí.
func hold_still() -> Vector2:
	return global_position


## Si con esto espera firme en su lugar.
func holds_with(_animation: StringName) -> bool:
	return false


## Del medio del cuerpo a su frente, en píxeles.
func front_at(_low: float, _high: float) -> float:
	return 40


func is_at(_low: float, _high: float) -> bool:
	return true


## Hasta dónde le llegaron las raíces.
func show_infection(level: int) -> void:
	var shape := get_node("Body/Shape") as ExplorerFighterShape
	if shape != null:
		shape.infection = level


## La hora de la pelea, para la sombra. Las provisorias no la usan.
func light_from(_minutes_since_dawn: float) -> void:
	pass


func body_position() -> Vector2:
	return _body.global_position


func _start(animation: StringName) -> void:
	_acting = animation
	_player.clear_queue()
	_player.play(animation, 0.1)
