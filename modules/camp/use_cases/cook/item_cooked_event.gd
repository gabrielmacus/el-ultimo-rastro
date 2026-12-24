class_name ItemCookedEvent
extends GameEvent
## Un explorador cocinó algo y se lo comió.

var explorer_id: int
var item: ResourceType


func _init(id: int, cooked: ResourceType) -> void:
	explorer_id = id
	item = cooked
