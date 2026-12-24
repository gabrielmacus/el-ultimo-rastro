class_name RuinEnteredEvent
extends GameEvent
## Un explorador entró a una ruina.

var ruin: RuinData


func _init(what: RuinData) -> void:
	ruin = what
