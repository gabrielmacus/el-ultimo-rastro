class_name SourceData
extends RefCounted
## Un árbol, una roca o una planta en particular: dónde está y cuánto le queda.

var type: ResourceSourceType
var position: Vector2   # metros
var width: float   # metros desde el centro hasta el borde: de algo ancho se junta desde más lejos
var uses_left: int


func _init(source_type: ResourceSourceType, source_position: Vector2, source_width := 0.0) -> void:
	type = source_type
	position = source_position
	width = source_width
	uses_left = source_type.uses
