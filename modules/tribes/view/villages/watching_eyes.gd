class_name WatchingEyes
extends Node2D
## Los que miran llegar desde atrás de las hojas. De lejos se ven los ojos; al acercarse, ya no están.

const EYES := Color("f2e6c4")
const PUPIL := Color("20140c")
const APART := 3.5        # píxeles del medio a cada ojo
const GONE_AT := 5.0      # metros
const FADES := 2.5
const BLINKS_EVERY := 3.1   # segundos
const BLINKS_FOR := 0.16

@export var places := PackedVector2Array()

var _time := 0.0


func _ready() -> void:
	material = CanvasItemMaterial.new()
	(material as CanvasItemMaterial).light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED


func _process(delta: float) -> void:
	_time += delta
	modulate.a = move_toward(modulate.a, 0.0 if PlaceView.is_seen_from(self, GONE_AT) else 1.0, FADES * delta)
	queue_redraw()


func _draw() -> void:
	for i in places.size():
		if fmod(_time + i * 1.3, BLINKS_EVERY) < BLINKS_FOR:
			continue
		for side: float in [-APART, APART]:
			var at := places[i] + Vector2(side, 0)
			draw_rect(Rect2(at + Vector2(-2, -1), Vector2(4, 2)), EYES)
			draw_rect(Rect2(at + Vector2(-0.5, -1), Vector2(1, 2)), PUPIL)
