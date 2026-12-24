class_name BonePile
extends Node2D
## Los restos de alguien que no salió.

const LOOKS: Array[String] = ["bones_1", "bones_2", "bones_3"]

var look := 0
var has_backpack := false   # era otro explorador


func _ready() -> void:
	if has_backpack:
		add_child(StoneWork.stand("bones_backpack", 5))
	else:
		StoneWork.lay(self, LOOKS[look % LOOKS.size()], Vector2.ZERO)
