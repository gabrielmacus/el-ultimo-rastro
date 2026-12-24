class_name MechanismUsedEvent
extends GameEvent
## Un explorador bajó una palanca de una ruina, o empujó la columna.

var explorer_id: int
var ruin: RuinData
var mechanism: MechanismData


func _init(id: int, where: RuinData, used: MechanismData) -> void:
	explorer_id = id
	ruin = where
	mechanism = used
