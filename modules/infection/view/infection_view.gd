class_name InfectionView
extends CanvasLayer
## Lo que el explorador siente de la infección, sin una palabra: despierta y se mira el brazo, se dobla cuando empeora y respira cuando
## afloja. El juego se frena un momento, y cualquier tecla lo saltea. Nunca en una pelea: ahí ya se ve.

## Un latido.
signal beat
signal eased
## Quedó enraizado, y ya está todo oscuro.
signal rooted

const DARK := Color(0.05, 0.0, 0.02)
const PAIN := Color(0.95, 0.15, 0.3)
const RELIEF := Color(0.55, 0.9, 0.4)
const CLOSER := 1.7   # cuánto se acerca la cámara al despertar
# Dónde está el antebrazo en cada pose, en píxeles del dibujo desde los pies
const ARM_OUT := Vector2(26, -112)
const ARM_DOWN := Vector2(10, -34)
const LOOKING := 0.3   # en qué parte del gesto se queda
const BENT := 0.4
const BODY: Texture2D = preload("res://modules/world/view/things/rooted_body_1.png")   # como los del camino
const COVERS := 2.6      # segundos que tardan las raíces en taparlo
const GRABS := 0.12      # y cuánto crecen por segundo a sus pies, si se queda quieto
const BREAKS := 1.6      # al caminar se cortan enseguida

@export var explorer: PlayerView
@export var mark: MarkView
@export var screen: CanvasLayer

var _waiting: Array[int] = []   # pasos que todavía no se vieron
var _seen := 0
var _playing: Tween
var _is_rooted := false
var _stood_at := Vector2.INF
var _body_roots := BodyRoots.new()
var _body := Sprite2D.new()
var _veil := ColorRect.new()
var _roots := EdgeRoots.new()
var _arm := MarkGlyph.new()

@onready var _shape: PlayerSprite = explorer.get_node("Shape")
@onready var _camera: Camera2D = explorer.get_node("Camera")


func _ready() -> void:
	_veil.color = Color(DARK, 0)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_roots)
	add_child(_veil)
	_arm.hide()
	_arm.z_index = 1
	_arm.scale = Vector2.ONE * 0.45
	_shape.add_child(_arm)
	_body.texture = BODY
	_body.scale = Vector2.ONE * StillSprite.SIZE
	_body.modulate.a = 0
	explorer.add_child(_body)
	explorer.add_child(_body_roots)
	_seen = InfectionModule.get_infection.handle(explorer.explorer_id)
	_roots.show_level(_seen)
	EventBus.subscribe(SpasmEvent, _on_spasm)
	EventBus.subscribe(InfectionSpreadEvent, _on_spread)
	EventBus.subscribe(InfectionRecededEvent, _on_receded)
	EventBus.subscribe(RootedEvent, _on_rooted)


func _exit_tree() -> void:
	EventBus.unsubscribe(SpasmEvent, _on_spasm)
	EventBus.unsubscribe(InfectionSpreadEvent, _on_spread)
	EventBus.unsubscribe(InfectionRecededEvent, _on_receded)
	EventBus.unsubscribe(RootedEvent, _on_rooted)


# Espera a estar de vuelta en el mapa, y entero
func _process(delta: float) -> void:
	if _playing != null or get_tree().paused:
		return
	_grab_feet(delta)
	if ActorsModule.get_condition.is_held(explorer.explorer_id):
		return
	if _is_rooted:
		_take_root()
		return
	if _waiting.is_empty():
		return
	var level: int = _waiting.pop_front()
	if level > _seen:
		_worsen(level)
	elif level < _seen:
		_ease(level)
	_seen = level


func _physics_process(delta: float) -> void:
	if not get_tree().paused:
		InfectionModule.run_spasms.handle(explorer.explorer_id, delta)


# Cualquier tecla o toque lo saltea
func _input(event: InputEvent) -> void:
	if _playing != null and not _is_rooted and event.is_pressed() and not event.is_echo():
		get_viewport().set_input_as_handled()
		_playing.custom_step(60)


# Con la marca al máximo, la próxima caída es la última: apenas se queda quieto, las raíces le buscan los pies
func _grab_feet(delta: float) -> void:
	var is_still := explorer.global_position.is_equal_approx(_stood_at)
	_stood_at = explorer.global_position
	if _seen == InfectionRepository.MAXIMUM and is_still:
		_body_roots.grown = minf(_body_roots.grown + GRABS * delta, BodyRoots.FEET)
	else:
		_body_roots.grown = maxf(_body_roots.grown - BREAKS * delta, 0)


# Le ganó: tendido, las raíces lo tapan y queda como los del camino. No se saltea: es corto, y es el final
func _take_root() -> void:
	_begin()
	screen.hide()
	_shape.is_out = true
	var usual := _camera.zoom
	_playing.tween_property(_camera, "zoom", usual * CLOSER, 0.8)
	_playing.parallel().tween_property(_body_roots, "grown", 1.0, COVERS)
	for i in 2:
		_throb(_seen, 0.4)
	_playing.tween_property(_body, "modulate:a", 1.0, 0.8)
	_playing.parallel().tween_property(_shape, "modulate:a", 0.0, 0.8)
	_playing.parallel().tween_property(_body_roots, "modulate:a", 0.0, 1.2)   # ese dibujo ya trae las suyas
	_playing.tween_interval(1.4)
	_playing.tween_property(_veil, "color:a", 1.0, 1.2)
	_playing.tween_callback(func() -> void:
		_playing = null
		_is_rooted = false
		_camera.zoom = usual
		_shape.modulate.a = 1
		_body.modulate.a = 0
		_body_roots.grown = 0
		_body_roots.modulate.a = 1
		rooted.emit())


## Al empezar: tendido en el piso, se levanta y se encuentra la marca.
func wake_up() -> void:
	_begin()
	screen.hide()
	_shape.is_out = true
	_veil.color.a = 1
	_arm.level = 0
	var usual := _camera.zoom
	_camera.zoom = usual * CLOSER
	_playing.tween_property(_veil, "color:a", 0.0, 1.3)
	_playing.tween_callback(func() -> void: _shape.is_out = false)
	_playing.tween_interval(0.7)
	_playing.tween_callback(_look_at_arm)
	_playing.tween_interval(0.5)
	for i in _seen:
		_throb(i + 1, 0.35)
	_playing.tween_interval(0.5)
	_playing.tween_callback(_straighten)
	_playing.tween_property(_camera, "zoom", usual, 0.6)
	_playing.tween_callback(screen.show)
	_finish()


func _worsen(level: int) -> void:
	_begin()
	_arm.level = _seen
	_playing.tween_callback(func() -> void: _hold(&"pick_up", BENT, ARM_DOWN))
	_throb(_seen, 0.6)
	_throb(level, 0.75)
	_playing.tween_callback(_show_level.bind(level))
	_playing.tween_interval(0.5)
	_playing.tween_callback(_straighten)
	_finish()


func _ease(level: int) -> void:
	_begin()
	_arm.level = _seen
	_arm.glow = RELIEF
	_veil.color = Color(RELIEF, 0)
	_playing.tween_callback(_look_at_arm)
	_playing.tween_interval(0.5)
	_playing.tween_callback(func() -> void:
		_arm.level = level
		_arm.pulse()
		_show_level(level)
		eased.emit())
	_playing.tween_property(_veil, "color:a", 0.22, 0.25)
	_playing.tween_property(_veil, "color:a", 0.0, 0.7)
	_playing.tween_callback(_straighten)
	_finish()


# Un espasmo: se dobla un instante, sin frenar el juego
func _on_spasm(event: SpasmEvent) -> void:
	if event.explorer_id != explorer.explorer_id or _playing != null:
		return
	if not event.is_starting:
		_straighten()
		return
	_arm.level = _seen
	_arm.glow = PAIN
	_arm.pulse()
	_hold(&"pick_up", BENT, ARM_DOWN)
	_roots.clench()
	beat.emit()
	_veil.color = Color(DARK, 0.35)
	create_tween().tween_property(_veil, "color:a", 0.0, RunSpasmsHandler.LASTS)


func _show_level(level: int) -> void:
	mark.show_level(level)
	_roots.show_level(level)


# Late, se oscurece y vuelve
func _throb(level: int, dark: float) -> void:
	_playing.tween_callback(func() -> void:
		_arm.level = level
		_arm.pulse()
		beat.emit())
	_playing.tween_property(_veil, "color:a", dark, 0.12)
	_playing.tween_property(_veil, "color:a", 0.0, 0.5)


func _begin() -> void:
	get_tree().paused = true
	_shape.process_mode = Node.PROCESS_MODE_ALWAYS
	_camera.process_mode = Node.PROCESS_MODE_ALWAYS
	_arm.glow = PAIN
	_veil.color = Color(DARK, 0)
	_playing = create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)


func _finish() -> void:
	_playing.tween_callback(func() -> void:
		_playing = null
		_shape.process_mode = Node.PROCESS_MODE_INHERIT
		_camera.process_mode = Node.PROCESS_MODE_INHERIT
		get_tree().paused = false)


func _look_at_arm() -> void:
	_hold(&"reach", LOOKING, ARM_OUT)


func _hold(gesture: StringName, part: float, arm: Vector2) -> void:
	explorer.work(gesture, Vector2.RIGHT, part)
	_arm.position = arm * _shape.sheet.size
	_arm.show()


func _straighten() -> void:
	_arm.hide()
	explorer.stop_working()


func _on_spread(event: InfectionSpreadEvent) -> void:
	_heed(event.explorer_id, event.level)


func _on_receded(event: InfectionRecededEvent) -> void:
	_heed(event.explorer_id, event.level)


func _on_rooted(event: RootedEvent) -> void:
	_is_rooted = event.explorer_id == explorer.explorer_id


func _heed(explorer_id: int, level: int) -> void:
	if explorer_id != explorer.explorer_id:
		return
	if _veil.color.a == 1:   # está todo oscuro: lo ve al despertar
		_waiting.clear()
		_seen = level
		_show_level(level)
		return
	if EncountersModule.get_encounter.handle() != null:
		_seen = level
		_show_level(level)
	else:
		_waiting.append(level)
