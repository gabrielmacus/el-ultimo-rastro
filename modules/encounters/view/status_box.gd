class_name StatusBox
extends Control
## El nombre y la vida de quien pelea, y lo que tiene encima (defensa, estados).

const WARNING := Color("ffd966")

## Para los de abajo de la pantalla: los estados se escriben hacia arriba.
@export var grows_up := false

@onready var _title: Label = $Rows/Title
@onready var _bar: ProgressBar = $Rows/Bar
@onready var _amount: Label = $Rows/Bar/Amount
@onready var _note: Label = $Rows/Note
@onready var _statuses: VBoxContainer = $Statuses


func _ready() -> void:
	if grows_up:
		_statuses.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		_statuses.offset_left = 14
		_statuses.offset_right = -8
		_statuses.offset_top = -90
		_statuses.offset_bottom = -6
		_statuses.alignment = BoxContainer.ALIGNMENT_END


func open(title: String, health: int, maximum: int) -> void:
	_title.text = title
	_bar.max_value = maximum
	_bar.value = health
	_write(health)


func show_health(health: int) -> void:
	_write(health)
	create_tween().tween_property(_bar, "value", health, 0.35).set_trans(Tween.TRANS_QUAD)


func show_maximum(maximum: int) -> void:
	_bar.max_value = maximum
	_write(int(_bar.value))


func show_note(note: String, color := WARNING) -> void:
	_note.text = note
	_note.modulate = color


## Un renglón por estado: lo que tiene escrito es lo que significa.
func show_statuses(lines: Dictionary[StatusType, String]) -> void:
	for child in _statuses.get_children():
		child.queue_free()
	for type in lines:
		var label := Label.new()
		label.text = lines[type]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 17)
		label.add_theme_color_override("font_color", type.color)
		label.add_theme_color_override("font_outline_color", InkBrush.INK)
		label.add_theme_constant_override("outline_size", 8)
		_statuses.add_child(label)


func _write(health: int) -> void:
	_amount.text = "%d/%d" % [health, _bar.max_value]
