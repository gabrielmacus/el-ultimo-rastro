class_name TorchView
extends Node2D
## Un brasero encendido, con la llama y la luz que tiemblan.

const TALL := 34.0       # píxeles
const EVERY := 0.09      # segundos entre un temblor y otro
const POLE := Color("4a3b2c")
const BOWL := Color("6e5a44")
const FLAMES: Array[Color] = [Color("d9531e"), Color("f59a2f"), Color("ffe08a")]
const LIT := Color(1.0, 0.72, 0.4)
const ENERGY := 1.15

var _light: PointLight2D
var _next := 0.0
var _sway := PackedFloat32Array([0, 0, 0])


func _ready() -> void:
	_light = RuinView.glow(Vector2.UP * TALL * 0.4, 1.25, LIT, ENERGY)
	add_child(_light)


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0:
		return
	_next = EVERY
	_light.energy = ENERGY * randf_range(0.82, 1.0)
	for i in _sway.size():
		_sway[i] = randf_range(-3, 3)
	queue_redraw()


func _draw() -> void:
	draw_line(Vector2.ZERO, Vector2.UP * TALL, POLE, 4)
	draw_line(Vector2(-8, 1), Vector2(8, 1), POLE, 4)
	for i in FLAMES.size():
		var wide := 9.0 - i * 3
		var high := 24.0 - i * 7 + _sway[(i + 1) % 3]
		draw_colored_polygon(PackedVector2Array([
			Vector2(-wide, -TALL - 3), Vector2(-wide * 0.5 + _sway[i] * 0.4, -TALL - 3 - high * 0.5), Vector2(_sway[i], -TALL - 3 - high),
			Vector2(wide * 0.6 + _sway[i] * 0.4, -TALL - 3 - high * 0.45), Vector2(wide, -TALL - 3)]), FLAMES[i])
	draw_colored_polygon(PackedVector2Array([Vector2(-11, -TALL - 5), Vector2(11, -TALL - 5), Vector2(6, -TALL + 4), Vector2(-6, -TALL + 4)]), BOWL)
