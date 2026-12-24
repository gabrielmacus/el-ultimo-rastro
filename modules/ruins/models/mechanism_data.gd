class_name MechanismData
extends RefCounted
## Algo de la sala que se puede mover: una palanca con un signo, o la columna rota.

const COLUMN_REACH := 2.2   # metros del medio a cada punta, ya tumbada

var id: int
var position: Vector2   # metros
var word: WordType      # el signo de la palanca. null = es la columna
var is_right := false   # si es la que frena las paredes
var is_used := false


func _init(sign_shown: WordType, place: Vector2, frees := false) -> void:
	word = sign_shown
	position = place
	is_right = frees


func is_column() -> bool:
	return word == null
