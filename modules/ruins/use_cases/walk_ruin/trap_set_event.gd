class_name TrapSetEvent
extends GameEvent
## La ruina tiene, o suelta, un peligro: algo flojo en un lugar o algo que rueda por un camino.

var type: HazardType
var way: PackedVector2Array   # metros. Un solo punto si se queda quieto
var leads_to: Vector2         # adónde se cae, si se cae


func _init(trap: HazardType, along: PackedVector2Array, down_to := HazardData.NOWHERE) -> void:
	type = trap
	way = along
	leads_to = down_to
