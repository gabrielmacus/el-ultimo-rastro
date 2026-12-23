class_name FoePanel
extends Control
## Lo que se lee de un animal en la pelea: su vida, sus estados y lo que está por hacer. Si hay varios, también es
## donde se elige contra cuál va una carta.

signal chosen

## Dónde va todo cuando hay más de uno: arriba de cada animal.
const BOX_TOP := 74.0
const NARROW := 200.0   # con menos, lo que está por hacer ocupa un renglón más
const NARROW_BOX_TOP := 104.0
const BUBBLE_TOP := 8.0
const BUBBLE_WIDTH := 220.0

@onready var box: StatusBox = $Box
@onready var _warning: Control = $Warning
@onready var _label: Label = $Warning/Label
@onready var _target: Button = $Target

var _at_a_glance: String
var _in_numbers: String


func _ready() -> void:
	_warning.mouse_entered.connect(func() -> void: _label.text = _in_numbers)
	_warning.mouse_exited.connect(func() -> void: _label.text = _at_a_glance)
	_target.pressed.connect(chosen.emit)
	hide_warning()
	set_choosable(false)


## Solo, queda como está en la escena.
func stand_over(center: float, width: float) -> void:
	box.scale = Vector2.ONE * minf(1, width / box.size.x)
	box.position = Vector2(center - box.size.x * box.scale.x / 2, BOX_TOP if width > NARROW else NARROW_BOX_TOP)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.custom_minimum_size.x = minf(BUBBLE_WIDTH, width - 30)
	_warning.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_warning.position = Vector2(center - _label.custom_minimum_size.x / 2 - 18, BUBBLE_TOP)
	_target.position = Vector2(center - width / 2, box.position.y - 8)
	_target.size = Vector2(width, 340 - box.position.y)


## Sin nada para leer: solo el recuadro para elegir a quien está ahí.
func stand_as_target(place: Rect2) -> void:
	box.hide()
	_target.position = place.position
	_target.size = place.size


func warn(at_a_glance: String, in_numbers: String) -> void:
	_at_a_glance = at_a_glance
	_in_numbers = in_numbers
	_label.text = at_a_glance
	_warning.reset_size()
	_warning.show()


func hide_warning() -> void:
	_warning.hide()


func set_choosable(can_be: bool) -> void:
	_target.visible = can_be
