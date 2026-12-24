class_name ExplorerBeatenEvent
extends GameEvent
## Un explorador no aguantó lo que le tocó. Le pasa lo mismo que si perdiera una pelea.

var explorer_id: int


func _init(id: int) -> void:
	explorer_id = id
