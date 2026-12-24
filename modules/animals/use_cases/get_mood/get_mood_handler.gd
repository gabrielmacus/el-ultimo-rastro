class_name GetMoodHandler
extends RefCounted
## Consulta: en qué anda un animal del mapa.

var _animals: AnimalRepository


func _init(animals: AnimalRepository) -> void:
	_animals = animals


func handle(id: int) -> Mood.Kind:
	return _animals.get_animal(id).mood if _animals.has_animal(id) else Mood.Kind.ROAMING


## A quién le presta atención.
func target_of(id: int) -> int:
	return _animals.get_animal(id).target


## Si a quien le presta atención es un explorador, y no otro del mapa.
func is_after_explorer(id: int) -> bool:
	return target_of(id) != 0 and not _animals.has_animal(target_of(id))


## Si está acechando y el pasto lo tapa.
func is_hidden(id: int) -> bool:
	return handle(id) == Mood.Kind.LURKING and _animals.get_animal(id).is_hidden


## De 0 a 1: cuánto lo está molestando el ruido mientras duerme. Todavía se puede volver a dormir.
func unrest_of(id: int) -> float:
	return _animals.get_animal(id).unrest if _animals.has_animal(id) else 0.0


## A quién oyó el que duerme.
func disturbed_by(id: int) -> int:
	return _animals.get_animal(id).disturbed_by


## Segundos que le falta quedarse quieto, porque recién despierta o quedó aturdido. Dormido, no se sabe.
func still_for(id: int) -> float:
	if not _animals.has_animal(id):
		return 0
	var animal := _animals.get_animal(id)
	return INF if animal.is_asleep else maxf(animal.still_for, 0)
