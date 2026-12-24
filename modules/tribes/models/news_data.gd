class_name NewsData
extends RefCounted
## Algo que los de una tribu todavía no saben, y quién se lo va a contar.

var teller: int   # 0 = les llega de otros
var tribe: TribeType
var deed: Deed.Kind
var worth: int


func _init(who: int, whose: TribeType, what: Deed.Kind, how_much: int) -> void:
	teller = who
	tribe = whose
	deed = what
	worth = how_much
