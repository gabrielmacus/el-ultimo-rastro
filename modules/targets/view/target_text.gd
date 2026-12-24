class_name TargetText
extends RefCounted
## Lo que dice el cartel de algo que se puede usar.

var words: String
var is_available: bool


func _init(what: String, can_use := true) -> void:
	words = what
	is_available = can_use
