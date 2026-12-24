class_name CameraMoment
extends Node
## Un momento en que el juego se frena y la cámara va a mirar algo, para que se entienda qué está pasando. Nada corre mientras tanto.

const GOES := 0.35   # segundos en ir de una cosa a otra

var camera: Camera2D
var moves: Node   # lo único que se sigue moviendo: lo que se mira


## `places`: en metros, en orden. Si el juego ya está frenado por otra cosa, no hace nada.
func look(places: PackedVector2Array, lasts: float) -> void:
	if get_tree().paused:
		queue_free()
		return
	get_tree().paused = true
	var mode := camera.process_mode
	camera.process_mode = Node.PROCESS_MODE_ALWAYS
	if moves != null:
		moves.process_mode = Node.PROCESS_MODE_ALWAYS
	var from := camera.global_position
	var tween := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for place in places:
		tween.tween_property(camera, "offset", IsoProjection.to_screen(place) - from, GOES)
		tween.tween_interval(lasts)
	tween.tween_property(camera, "offset", Vector2.ZERO, GOES)
	tween.tween_callback(func() -> void:
		camera.process_mode = mode
		if is_instance_valid(moves):
			moves.process_mode = Node.PROCESS_MODE_INHERIT
		get_tree().paused = false
		queue_free())
