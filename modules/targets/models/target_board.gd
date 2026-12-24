class_name TargetBoard
extends RefCounted
## Quiénes ofrecen cosas para usar, y cuál está elegida.

var offers: Array[Callable] = []   # cada una: desde una posición, qué hay al alcance (Array[TargetData])
var current: TargetData
var is_in_use := false   # con la tecla apretada no se cambia


func at_reach(position: Vector2) -> Array[TargetData]:
	var found: Array[TargetData] = []
	for offer in offers:
		found.append_array(offer.call(position) as Array[TargetData])
	return found
