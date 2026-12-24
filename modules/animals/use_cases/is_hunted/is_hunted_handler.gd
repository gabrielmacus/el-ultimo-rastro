class_name IsHuntedHandler
extends RefCounted
## Consulta: si alguno del mapa le avisa, lo acecha, lo persigue o pelea con él.

const HUNTING: Array[Mood.Kind] = [Mood.Kind.WARNING, Mood.Kind.LURKING, Mood.Kind.CHASING, Mood.Kind.CLASHING]

var _animals: AnimalRepository


func _init(animals: AnimalRepository) -> void:
	_animals = animals


func handle(id: int) -> bool:
	return _animals.ids().any(func(other: int) -> bool:
		var animal := _animals.get_animal(other)
		return animal.target == id and animal.mood in HUNTING)
