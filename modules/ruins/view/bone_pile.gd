class_name BonePile
extends Node2D
## Los restos de alguien que no salió.

const LOOKS: Array[String] = ["bones_1", "bones_2", "bones_3"]

var look := 0


func _ready() -> void:
	add_child(StoneWork.stand(LOOKS[look % LOOKS.size()]))
