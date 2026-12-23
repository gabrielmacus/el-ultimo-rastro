class_name SleptEvent
extends GameEvent
## El grupo durmió hasta la mañana siguiente.

var energy_recovered: int


func _init(recovered: int) -> void:
	energy_recovered = recovered
