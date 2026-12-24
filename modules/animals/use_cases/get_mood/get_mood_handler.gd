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
