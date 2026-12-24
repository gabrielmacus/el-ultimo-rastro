class_name TouchControls
extends Control
## Los controles para jugar con los dedos: una palanca a la izquierda y botones a la derecha. Hacen lo mismo que las teclas, así
## que nadie más se entera. Solo aparecen si la pantalla es táctil, y se guardan cuando el juego está en pausa: ahí se tocan
## los botones de cada pantalla.

const FINGER := 44.0       # píxeles de alto, por lo menos, de lo que se toca
const REACH := 80.0        # píxeles hasta donde se corre la palanca
const KNOB := 38.0
const DEAD := 0.2          # qué parte del recorrido no cuenta
const LEFT := 0.45         # hasta qué parte del ancho se puede apoyar la palanca
const TOP := 0.3           # y desde qué parte del alto
const TOLERANCE := 12.0    # píxeles de más alrededor de un botón
const SEEN := 0.85         # algo transparentes: atrás sigue la selva
const PAPER := Vector2(1.15, 0.7)   # cuánto miden de ancho y de alto, según su radio
const STYLES: Array[StringName] = [&"MainButton", &"Button", &"Button"]   # del tema
const DIRECTIONS: Dictionary[StringName, Vector2] = {
	&"move_left": Vector2.LEFT, &"move_right": Vector2.RIGHT, &"move_up": Vector2.UP, &"move_down": Vector2.DOWN,
}
const BUTTONS: Array[StringName] = [&"gather", &"camp", &"backpack"]
const NAMES: Array[String] = ["Usar", "Acampar", "Mochila"]
const RADII: Array[float] = [62.0, 46.0, 46.0]
const CORNERS: Array[Vector2] = [Vector2(110, 120), Vector2(245, 85), Vector2(95, 255)]   # desde abajo a la derecha

var _stick_finger := -1
var _stick := Vector2.ZERO      # dónde se apoyó
var _pull := Vector2.ZERO       # para dónde y cuánto, de 0 a 1
var _held: Dictionary[int, StringName] = {}   # qué botón aprieta cada dedo
var _put_away: Array[StringName] = []         # lo que ahora no sirve, y no se muestra


static func is_used() -> bool:
	return DisplayServer.is_touchscreen_available() or Input.is_emulating_touch_from_mouse()


## La tecla, para un cartel. Sin teclado no se nombra.
static func key(text: String) -> String:
	return "" if is_used() else text


## Lo que se toca con el dedo es más alto que lo que se toca con el mouse.
static func fit(control: Control) -> void:
	if is_used():
		control.custom_minimum_size.y = maxf(control.custom_minimum_size.y, FINGER)


## Un botón que ahí no sirve para nada se guarda, hasta que vuelva a servir.
func offer(action: StringName, is_useful: bool) -> void:
	if is_useful == (action not in _put_away):
		return
	if is_useful:
		_put_away.erase(action)
	else:
		_put_away.append(action)
	queue_redraw()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	self_modulate.a = SEEN
	visible = is_used()
	set_process(visible)
	set_process_input(visible)


func _exit_tree() -> void:
	_let_go()


func _process(_delta: float) -> void:
	var is_free := not get_tree().paused
	if visible and not is_free:
		_let_go()
	visible = is_free


# Si se minimiza el juego con un dedo apoyado, nadie avisa que se levantó
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_let_go()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = make_input_local(event)
		if touch.pressed:
			_press(touch.index, touch.position)
		else:
			_release(touch.index)
	elif event is InputEventScreenDrag and (event as InputEventScreenDrag).index == _stick_finger:
		_tilt((make_input_local(event) as InputEventScreenDrag).position)


func _press(finger: int, place: Vector2) -> void:
	for i in BUTTONS.size():
		if BUTTONS[i] not in _put_away and place.distance_to(_center(i)) <= RADII[i] + TOLERANCE:
			_held[finger] = BUTTONS[i]
			_send(BUTTONS[i], 1)
			queue_redraw()
			return
	if _stick_finger < 0 and place.x < size.x * LEFT and place.y > size.y * TOP:
		_stick_finger = finger
		_stick = place
		_tilt(place)


func _release(finger: int) -> void:
	if finger == _stick_finger:
		_stick_finger = -1
		_push(Vector2.ZERO)
	if _held.has(finger):
		var action := _held[finger]
		_held.erase(finger)
		_send(action, 0)
	queue_redraw()


func _let_go() -> void:
	for finger: int in _held.keys() + [_stick_finger]:
		_release(finger)


func _tilt(place: Vector2) -> void:
	var pull := ((place - _stick) / REACH).limit_length()
	_push(pull if pull.length() > DEAD else Vector2.ZERO)
	queue_redraw()


func _push(pull: Vector2) -> void:
	for action in DIRECTIONS:
		var now := maxf(0, pull.dot(DIRECTIONS[action]))
		if now != maxf(0, _pull.dot(DIRECTIONS[action])):
			_send(action, now)
	_pull = pull


func _send(action: StringName, strength: float) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = strength > 0
	event.strength = strength
	Input.parse_input_event(event)


func _center(button: int) -> Vector2:
	return size - CORNERS[button]


func _draw() -> void:
	var center := _stick if _stick_finger >= 0 else Vector2(150, size.y - 150)
	_draw_paper(center, Vector2.ONE * REACH, &"pressed", &"Button")
	_draw_paper(center + _pull * REACH, Vector2.ONE * KNOB, &"pressed" if _stick_finger >= 0 else &"normal", &"MainButton")
	for i in BUTTONS.size():
		if BUTTONS[i] in _put_away:
			continue
		_draw_paper(_center(i), PAPER * RADII[i], &"pressed" if BUTTONS[i] in _held.values() else &"normal", STYLES[i])
		var letters := get_theme_font_size(&"font_size", STYLES[i])
		draw_string(get_theme_font(&"font", STYLES[i]), _center(i) + Vector2(-RADII[i], letters * 0.3), NAMES[i],
			HORIZONTAL_ALIGNMENT_CENTER, RADII[i] * 2, letters, get_theme_color(&"font_color", STYLES[i]))


func _draw_paper(center: Vector2, half: Vector2, state: StringName, style: StringName) -> void:
	draw_style_box(get_theme_stylebox(state, style), Rect2(center - half, half * 2))
