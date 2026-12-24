class_name OptionView
extends Button
## Una opción de un lugar, como una carta: qué es, qué cuesta y qué se puede esperar.

@onready var _title: Label = $Rows/Title
@onready var _cost: Label = $Rows/Cost
@onready var _promise: Label = $Rows/Promise


func show_option(option: PlaceOption) -> void:
	_title.text = StoryText.read(option.text)
	_cost.text = PlaceText.cost(option)
	_cost.visible = _cost.text != ""
	_promise.text = PlaceText.promise(option)
	disabled = not PlacesModule.can_choose.handle(option)
	modulate = Color(0.6, 0.6, 0.6) if disabled else Color.WHITE
