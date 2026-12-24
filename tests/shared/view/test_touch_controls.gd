extends GutTest
## Jugar con los dedos: la palanca y los botones hacen lo mismo que las teclas.

const WALKING: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]

var _controls: TouchControls


func before_each() -> void:
	Input.emulate_touch_from_mouse = true
	_controls = TouchControls.new()
	add_child_autofree(_controls)
	_controls.size = Vector2(1000, 600)


func after_each() -> void:
	get_tree().paused = false
	Input.emulate_touch_from_mouse = false


func test_they_only_appear_on_a_touch_screen() -> void:
	assert_true(_controls.visible)
	assert_eq(TouchControls.key("[E] "), "")
	Input.emulate_touch_from_mouse = false
	if DisplayServer.is_touchscreen_available():
		pending("esta pantalla es táctil")
		return
	var others: TouchControls = add_child_autofree(TouchControls.new())
	assert_false(others.visible)
	assert_eq(TouchControls.key("[E] "), "[E] ")


func test_the_stick_walks_where_it_is_pulled_and_stops_when_let_go() -> void:
	await _touch(0, Vector2(200, 400), true)
	assert_eq(_way(), Vector2.ZERO, "apoyar el dedo no mueve")
	await _drag(0, Vector2(300, 400))
	assert_eq(_way(), Vector2.RIGHT)
	await _drag(0, Vector2(200, 300))
	assert_eq(_way(), Vector2.UP)
	await _drag(0, Vector2(205, 400))
	assert_eq(_way(), Vector2.ZERO, "un temblor no cuenta")
	await _drag(0, Vector2(100, 500))
	assert_almost_eq(_way(), Vector2(-1, 1).normalized(), Vector2(0.01, 0.01))
	await _touch(0, Vector2(100, 500), false)
	assert_eq(_way(), Vector2.ZERO)


func test_a_button_is_held_as_long_as_the_finger_while_walking() -> void:
	await _touch(0, Vector2(200, 400), true)
	await _drag(0, Vector2(300, 400))
	await _touch(1, _controls._center(0), true)
	assert_true(Input.is_action_pressed(&"gather"))
	assert_eq(_way(), Vector2.RIGHT)
	await _touch(1, _controls._center(0), false)
	assert_false(Input.is_action_pressed(&"gather"))
	assert_eq(_way(), Vector2.RIGHT, "soltar un botón no frena")


func test_a_button_that_is_no_use_there_is_put_away() -> void:
	var camp := TouchControls.BUTTONS.find(&"camp")
	_controls.offer(&"camp", false)
	await _touch(0, _controls._center(camp), true)
	assert_false(Input.is_action_pressed("camp"))
	await _touch(0, _controls._center(camp), false)
	_controls.offer(&"camp", true)
	await _touch(0, _controls._center(camp), true)
	assert_true(Input.is_action_pressed("camp"))
	await _touch(0, _controls._center(camp), false)


func test_nothing_stays_pressed_when_the_game_pauses() -> void:
	await _touch(0, Vector2(200, 400), true)
	await _drag(0, Vector2(300, 400))
	await _touch(1, _controls._center(1), true)
	get_tree().paused = true
	await wait_process_frames(3)
	assert_false(_controls.visible)
	assert_eq(_way(), Vector2.ZERO)
	assert_false(Input.is_action_pressed(&"camp"))


## Son del mismo cuaderno que el resto: ni colores ni formas propias.
func test_they_are_drawn_with_the_theme() -> void:
	var text := FileAccess.get_file_as_string("res://shared/view/touch_controls.gd")
	for own: String in ["Color(", "draw_circle", "draw_arc"]:
		assert_false(text.contains(own), own)


func test_the_buttons_do_not_overlap() -> void:
	for i in TouchControls.BUTTONS.size():
		for j in i:
			assert_gt(TouchControls.CORNERS[i].distance_to(TouchControls.CORNERS[j]),
				TouchControls.RADII[i] + TouchControls.RADII[j] + TouchControls.TOLERANCE)


func _way() -> Vector2:
	return Input.get_vector(WALKING[0], WALKING[1], WALKING[2], WALKING[3])


func _touch(finger: int, place: Vector2, is_pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = place
	event.pressed = is_pressed
	_controls._input(event)
	await wait_process_frames(2)


func _drag(finger: int, place: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = finger
	event.position = place
	_controls._input(event)
	await wait_process_frames(2)
