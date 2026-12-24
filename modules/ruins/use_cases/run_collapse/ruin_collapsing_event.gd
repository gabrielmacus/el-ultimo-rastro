class_name RuinCollapsingEvent
extends GameEvent
## Sacaron lo que la sostenía: la ruina empieza a caerse.

var ruin: RuinData


func _init(what: RuinData) -> void:
	ruin = what
