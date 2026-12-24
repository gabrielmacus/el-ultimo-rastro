class_name BeatData
extends RefCounted
## Algo que le pasa a quien anda cerca: un pozo, un animal, gente, un lugar.

var kind: StringName
var position: Vector2   # metros
var is_threat: bool     # si pone nervioso; lo demás solo corta el aburrimiento


func _init(what: StringName, place: Vector2, threatens: bool) -> void:
	kind = what
	position = place
	is_threat = threatens
