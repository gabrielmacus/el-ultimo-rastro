class_name TreasureData
extends RefCounted
## Algo que hay para sacar en una ruina.

var id: int
var type: TreasureType
var position: Vector2   # metros
var is_taken := false
var has_woken := false   # si ya despertó a la ruina: sacarlo otra vez no cuenta


func _init(new_id: int, treasure_type: TreasureType, place: Vector2) -> void:
	id = new_id
	type = treasure_type
	position = place
