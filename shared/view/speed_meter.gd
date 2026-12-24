class_name SpeedMeter
extends PanelContainer
## Para saber por qué va lento en un equipo: cuántos cuadros por segundo hay, qué tarda, y botones para apagar de a una las cosas
## que más pesan. Está apagada: se prende y se apaga tocando el reloj tres veces. Solo en las versiones de prueba.

const TRIAL := "prueba"   # la característica que lleva la versión de prueba al exportarla
const TAPS := 3
const TOGETHER := 1.5     # segundos: más lentos, los toques no cuentan juntos
const EVERY := 0.5        # segundos entre una lectura y otra

@export var clock: Control
## Qué se puede apagar, con el nombre de su botón.
@export var suspects: Dictionary[String, NodePath] = {}

var _taps := 0
var _last_tap := -TOGETHER
var _wait := 0.0
var _frames := 0
var _worst := 0.0
var _process_time := 0.0
var _physics_time := 0.0
var _drawing_time := 0.0
var _board_time := 0.0

@onready var _reading: Label = $Rows/Reading
@onready var _switches: HFlowContainer = $Rows/Switches


static func is_available() -> bool:
	return OS.has_feature(TRIAL) or OS.has_feature("editor")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	set_process(false)
	set_process_input(is_available())
	for name_shown in suspects:
		var thing: CanvasItem = get_node(suspects[name_shown])
		_add_switch(name_shown, func(is_on: bool) -> void: thing.visible = is_on)
	_add_switch("Nitidez", func(is_on: bool) -> void:
		get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS if is_on else Window.CONTENT_SCALE_MODE_VIEWPORT)
	var limit := Engine.max_fps
	_add_switch("Tope de cuadros", func(is_on: bool) -> void: Engine.max_fps = limit if is_on else 0)


func _input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton   # un dedo también llega así
	if click == null or not click.pressed or not clock.get_global_rect().grow(TouchControls.FINGER / 2).has_point(click.position):
		return
	var now := Time.get_ticks_msec() / 1000.0
	_taps = _taps + 1 if now - _last_tap < TOGETHER else 1
	_last_tap = now
	if _taps == TAPS:
		_taps = 0
		toggle()


func toggle() -> void:
	visible = not visible
	set_process(visible)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), visible)
	_start_over()


func _process(delta: float) -> void:
	var screen := get_viewport().get_viewport_rid()
	_frames += 1
	_wait += delta
	_worst = maxf(_worst, delta)
	_process_time += Performance.get_monitor(Performance.TIME_PROCESS)
	_physics_time += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	_drawing_time += RenderingServer.viewport_get_measured_render_time_cpu(screen)
	_board_time += RenderingServer.viewport_get_measured_render_time_gpu(screen)
	if _wait >= EVERY:
		_reading.text = _describe()
		_start_over()


func _describe() -> String:
	var board := _board_time / _frames
	return "%d cuadros por segundo; el más lento, %.0f ms\nJuego %.1f ms, física %.1f, dibujar %.1f, placa %s\n%d dibujos, %d MB de imágenes, %s" % [
		roundi(_frames / _wait), _worst * 1000, _process_time / _frames * 1000, _physics_time / _frames * 1000,
		_drawing_time / _frames, "%.1f" % board if board > 0 else "(no la dice)",
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576, get_window().size]


func _start_over() -> void:
	_wait = 0
	_frames = 0
	_worst = 0
	_process_time = 0
	_physics_time = 0
	_drawing_time = 0
	_board_time = 0


func _add_switch(name_shown: String, turn: Callable) -> void:
	var switch := Button.new()
	switch.toggle_mode = true
	switch.button_pressed = true
	switch.focus_mode = Control.FOCUS_NONE
	switch.text = name_shown + ": sí"
	switch.toggled.connect(func(is_on: bool) -> void:
		switch.text = name_shown + (": sí" if is_on else ": no")
		turn.call(is_on))
	TouchControls.fit(switch)
	_switches.add_child(switch)
