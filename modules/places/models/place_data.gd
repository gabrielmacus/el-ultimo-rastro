class_name PlaceData
extends RefCounted
## Un lugar en particular.

var id: int
var type: PlaceType
var position: Vector2   # metros
var done: Array[PlaceOption] = []   # lo que ya se eligió, si vive gente


func _init(new_id: int, place_type: PlaceType, at: Vector2) -> void:
	id = new_id
	type = place_type
	position = at
