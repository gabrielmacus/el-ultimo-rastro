class_name SourceData
extends RefCounted
## Un árbol, una roca o una planta en particular: dónde está y cuánto le queda.

var type: ResourceSourceType
var position: Vector2   # metros
var uses_left: int


func _init(source_type: ResourceSourceType, source_position: Vector2) -> void:
	type = source_type
	position = source_position
	uses_left = source_type.uses
