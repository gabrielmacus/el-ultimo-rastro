class_name MarkNoticedEvent
extends GameEvent
## Alguien de una tribu le vio la marca a un explorador, y se queda mirándola.

const STARES := 1.8   # segundos

var tribesman_id: int
var explorer_id: int


func _init(id: int, seen_on: int) -> void:
	tribesman_id = id
	explorer_id = seen_on
