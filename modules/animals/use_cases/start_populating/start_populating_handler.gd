class_name StartPopulatingHandler
extends RefCounted
## La pantalla avisa en qué mapa viven y qué animales puede haber. Aparecen los primeros.

var _animals: AnimalRepository


func _init(animals: AnimalRepository) -> void:
	_animals = animals


func handle(map: MapData, types: Array[AnimalType]) -> void:
	_animals.map = map
	_animals.types = types
	EventBus.publish(AnimalsNeededEvent.new())
