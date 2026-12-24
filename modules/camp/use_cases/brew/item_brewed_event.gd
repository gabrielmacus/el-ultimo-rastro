class_name ItemBrewedEvent
extends GameEvent
## Un explorador preparó algo en la fogata.

var explorer_id: int
var brew: BrewType


func _init(id: int, prepared: BrewType) -> void:
	explorer_id = id
	brew = prepared
