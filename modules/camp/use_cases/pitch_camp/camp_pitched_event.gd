class_name CampPitchedEvent
extends GameEvent
## El grupo armó el campamento en un lugar nuevo. El anterior ya no está.

var position: Vector2   # metros
var minutes: int   # cuánto del día llevó


func _init(at: Vector2, spent_minutes: int) -> void:
	position = at
	minutes = spent_minutes
