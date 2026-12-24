class_name HazardLaidEvent
extends GameEvent
## En un lugar hay algo que cede si lo pisan: un pozo tapado, un piso flojo.

var hazard: HazardData


func _init(laid: HazardData) -> void:
	hazard = laid
