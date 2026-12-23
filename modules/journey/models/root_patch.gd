class_name RootPatch
extends RefCounted
## Una mata de raíces en el piso.

var position: Vector2   # metros
var toward: Vector2     # hacia dónde corre su savia: más o menos, hacia la raíz madre
var strength: float     # de 0 a 1


func _init(patch_position: Vector2, patch_toward: Vector2, patch_strength: float) -> void:
	position = patch_position
	toward = patch_toward
	strength = patch_strength
