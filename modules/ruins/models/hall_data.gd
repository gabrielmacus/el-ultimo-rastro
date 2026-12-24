class_name HallData
extends RefCounted
## Un pasillo entre dos salas.

var from: int   # salas, por su lugar en la lista
var to: int
var ends := PackedVector2Array()   # metros: el medio de cada boca y, si dobla, sus esquinas en el medio
var plug: Array[Vector2i] = []   # las celdas que se llenan si se derrumba, o que lo tapan de entrada. Vacío = ninguna
var rolls := false   # si puede pasar una piedra
var is_sealed := false   # tapado de entrada: se abre cuando se derrumba lo demás
var is_closed := false


func _init(from_room: int, to_room: int) -> void:
	from = from_room
	to = to_room


func length() -> float:
	var total := 0.0
	for i in range(1, ends.size()):
		total += ends[i - 1].distance_to(ends[i])
	return total


func middle() -> Vector2:
	return (ends[0] + ends[1]) / 2
