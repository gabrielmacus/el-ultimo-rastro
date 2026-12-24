class_name GetRivalHandler
extends RefCounted
## Consulta: con quién se está peleando en el mapa uno de los que andan por ahí. 0 = con nadie.

var _animals: AnimalRepository


func _init(animals: AnimalRepository) -> void:
	_animals = animals


func handle(id: int) -> int:
	return _animals.get_animal(id).rival if _animals.has_animal(id) else 0
