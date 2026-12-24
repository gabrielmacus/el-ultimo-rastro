class_name RuinEnteredEvent
extends GameEvent
## Un explorador entró a una ruina.

var explorer_id: int
var ruin: RuinData


func _init(id: int, what: RuinData) -> void:
	explorer_id = id
	ruin = what
