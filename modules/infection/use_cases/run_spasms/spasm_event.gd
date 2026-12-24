class_name SpasmEvent
extends GameEvent
## A un explorador lo dobla un espasmo, o se le pasa.

var explorer_id: int
var is_starting: bool


func _init(id: int, starting: bool) -> void:
	explorer_id = id
	is_starting = starting
