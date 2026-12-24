class_name RuinDugEvent
extends GameEvent
## En esta zona hay una ruina que se recorre por dentro.

var ruin: RuinData


func _init(dug: RuinData) -> void:
	ruin = dug
