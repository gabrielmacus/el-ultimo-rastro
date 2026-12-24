class_name DifficultyView
extends CanvasLayer
## Al empezar una partida: se elige la dificultad. La primera ya viene elegida.

signal chosen

@export var difficulties: Array[DifficultyType] = []

@onready var _options: VBoxContainer = $Veil/Rows/Options


func _ready() -> void:
	hide()
	for difficulty in difficulties:
		var button := Button.new()
		if difficulty == difficulties[0]:
			button.theme_type_variation = &"MainButton"
		button.text = difficulty.display_name
		button.custom_minimum_size = Vector2(0, 56)
		button.pressed.connect(_choose.bind(difficulty))
		_options.add_child(button)
		var told := Ink.write(StoryText.line(difficulty.told), &"Voice")
		told.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_options.add_child(told)


func ask() -> void:
	get_tree().paused = true
	show()
	(_options.get_child(0) as Button).grab_focus()


func _choose(difficulty: DifficultyType) -> void:
	JourneyModule.choose_difficulty.handle(difficulty)
	hide()
	get_tree().paused = false
	chosen.emit()
