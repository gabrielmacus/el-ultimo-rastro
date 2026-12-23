class_name ThingPlacement
extends RefCounted
## Una cosa puesta en el mapa.

var kind: ThingKind
var position: Vector2   # metros


func _init(thing_kind: ThingKind, thing_position: Vector2) -> void:
	kind = thing_kind
	position = thing_position
