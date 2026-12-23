class_name ClueFoundEvent
extends GameEvent
## Un explorador encontró una pista.

var explorer_id: int
var clue: ClueType


func _init(id: int, found: ClueType) -> void:
	explorer_id = id
	clue = found
