class_name ResourceAmountChangedEvent
extends GameEvent
## Cambió cuánto lleva el grupo de un recurso, sin haberlo juntado: se gastó, se ganó o se perdió.

var resource: ResourceType
var total: int   # cuánto hay ahora


func _init(changed: ResourceType, new_total: int) -> void:
	resource = changed
	total = new_total
