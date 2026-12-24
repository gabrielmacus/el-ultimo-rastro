class_name RuinRevealedEvent
extends GameEvent
## Un explorador ya sabe por dónde se llega a una ruina.

var explorer_id: int
var ruin: RuinData


func _init(id: int, shown: RuinData) -> void:
	explorer_id = id
	ruin = shown
