class_name GetClashTimeHandler
extends RefCounted
## Consulta: cuántos segundos lleva la pelea del mapa en la que está uno. -1 = no está en una, o solo ayuda.

var _animals: AnimalRepository


func _init(animals: AnimalRepository) -> void:
	_animals = animals


func handle(id: int) -> float:
	if not _animals.has_animal(id) or not _animals.has_animal(_animals.get_animal(id).rival):
		return -1
	var rival := _animals.get_animal(id).rival
	return _animals.get_animal(mini(id, rival)).busy_for if _animals.get_animal(rival).rival == id else -1.0


## Si a mitad de esa pelea van a cambiar de lado.
func circles(id: int) -> bool:
	return _animals.has_animal(id) and _animals.get_animal(id).circles


## Si ya se sabe que es el que cae.
func is_beaten(id: int) -> bool:
	return _animals.has_animal(id) and _animals.get_animal(id).is_beaten
