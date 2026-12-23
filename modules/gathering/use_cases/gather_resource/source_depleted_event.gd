class_name SourceDepletedEvent
extends GameEvent
## Algo que se podía juntar se agotó y ya no está.

var source_id: int


func _init(id: int) -> void:
	source_id = id
