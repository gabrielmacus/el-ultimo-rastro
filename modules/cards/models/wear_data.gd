class_name WearData
extends RefCounted
## Los usos que le quedan a un objeto. Si da varias cartas, todas comparten este.

var uses_left: int


func _init(uses: int) -> void:
	uses_left = uses
