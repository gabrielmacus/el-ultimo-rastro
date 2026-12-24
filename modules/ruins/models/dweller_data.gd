class_name DwellerData
extends RefCounted
## Alguien que vive adentro de una ruina y espera quieto: la estatua que la cuida, o uno tomado por la planta.

var id: int
var type: AnimalType
var places := PackedVector2Array()   # metros. El que tiene varios cambia de lugar cuando nadie mira
var stands := 0       # en cuál está
var owes := 0         # cuántas veces le falta cambiar de lugar
var is_awake := false


func _init(dweller_id: int, animal_type: AnimalType, where: PackedVector2Array) -> void:
	id = dweller_id
	type = animal_type
	places = where


## La que cuida la ruina: no la despierta el ruido.
func is_guardian() -> bool:
	return places.size() > 1
