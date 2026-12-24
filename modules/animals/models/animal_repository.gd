class_name AnimalRepository
extends RefCounted
## Los animales del mapa, por su identificador, y lo que hace falta para que aparezcan otros.

var map: MapData
var types: Array[AnimalType] = []
var quiet_until := 0.0   # minuto del juego hasta el que no se buscan entre ellos
var holes: Array[HazardData] = []   # los pozos del mapa
var explorers: Array[int] = []   # a quiénes pueden perseguir

var _animals: Dictionary[int, AnimalData] = {}


func add(id: int, animal: AnimalData) -> void:
	_animals[id] = animal


func has_animal(id: int) -> bool:
	return _animals.has(id)


func get_animal(id: int) -> AnimalData:
	return _animals[id]


func ids() -> Array[int]:
	return _animals.keys()


func remove(id: int) -> void:
	_animals.erase(id)


func has_type(type: AnimalType) -> bool:
	return _animals.values().any(func(animal: AnimalData) -> bool: return animal.type == type)
