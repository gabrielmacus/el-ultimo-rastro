class_name ItemUsedEvent
extends GameEvent
## Un explorador usó algo que llevaba, y se gastó.

var explorer_id: int
var item: ResourceType


func _init(id: int, used: ResourceType) -> void:
	explorer_id = id
	item = used
