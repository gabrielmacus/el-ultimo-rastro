class_name ChamberClosedEvent
extends GameEvent
## Se trabaron las puertas de una sala y sus paredes empiezan a cerrarse.

var ruin: RuinData


func _init(what: RuinData) -> void:
	ruin = what
