class_name RestedEvent
extends GameEvent
## El grupo descansó un rato en el campamento.

var minutes: int
var energy_recovered: int


func _init(rested_minutes: int, recovered: int) -> void:
	minutes = rested_minutes
	energy_recovered = recovered
