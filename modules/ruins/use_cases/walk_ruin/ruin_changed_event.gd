class_name RuinChangedEvent
extends GameEvent
## Se derrumbó un paso de la ruina, o se rompió una pared y se abrió otro.

var ruin: RuinData
var position: Vector2   # metros
var is_open: bool


func _init(what: RuinData, place: Vector2, opened: bool) -> void:
	ruin = what
	position = place
	is_open = opened
