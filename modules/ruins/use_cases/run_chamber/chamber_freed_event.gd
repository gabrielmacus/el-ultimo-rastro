class_name ChamberFreedEvent
extends GameEvent
## Las paredes se frenaron y las puertas se abrieron.

var ruin: RuinData
var is_jammed: bool   # si las trabó la columna


func _init(what: RuinData, by_column: bool) -> void:
	ruin = what
	is_jammed = by_column
