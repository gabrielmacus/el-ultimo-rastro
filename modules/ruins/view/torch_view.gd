class_name TorchView
extends Node2D
## Un brasero encendido, o una antorcha en la pared, con la luz que tiembla.

const EVERY := 0.09      # segundos entre un temblor y otro
const LAMPS := &"ruin_lamps"
const LIT := Color(1.0, 0.72, 0.4)

var energy := 1.15
var wide := 1.25
var is_hung := false     # la de la pared la cuelga quien la pone

var _light: PointLight2D
var _next := 0.0


func _ready() -> void:
	add_to_group(LAMPS)
	_light = RuinView.glow(Vector2.UP * 13, wide, LIT, energy)
	add_child(_light)
	if not is_hung:
		add_child(StoneWork.stand("brazier"))


func _process(delta: float) -> void:
	_next -= delta
	if _next <= 0:
		_next = EVERY
		_light.energy = energy * randf_range(0.82, 1.0)
