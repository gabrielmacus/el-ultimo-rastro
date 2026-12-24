class_name RootedEvent
extends GameEvent
## La infección le ganó a un explorador: quedó enraizado.

var explorer_id: int


func _init(id: int) -> void:
	explorer_id = id
