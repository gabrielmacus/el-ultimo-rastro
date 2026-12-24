class_name TargetData
extends RefCounted
## Algo que se puede usar desde donde está el explorador: qué clase de cosa es, cuál, y dónde toca el piso.

var kind: StringName   # quién lo ofrece: &"source", &"place"...
var id: int            # cuál, para quien lo ofrece
var position: Vector2  # metros
var width: float       # metros desde el centro hasta el borde


func _init(target_kind: StringName, target_id: int, at: Vector2, target_width := 0.0) -> void:
	kind = target_kind
	id = target_id
	position = at
	width = target_width


func is_same(other: TargetData) -> bool:
	return other != null and other.kind == kind and other.id == id
