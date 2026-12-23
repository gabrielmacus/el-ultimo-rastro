class_name Company
extends RefCounted
## Quién está con quién en el mapa: a quién ayuda cada uno y si le conviene pelear. Los que andan juntos se cuidan, y quien
## confía en un explorador lo cuida como a uno de los suyos.

const HELPS_FROM := 9.0   # metros: ve que a uno de los suyos lo atacan, y va
const JOINS_FROM := 7.0   # metros: entra a la pelea del explorador
const BESIDE := 5.0   # metros: a esta distancia cuentan como juntos
const TOO_STRONG := 1.5   # si el otro lado tiene más que esto de su aguante, no se le planta

var _animals: AnimalRepository
var _get_position: GetPositionHandler


func _init(animals: AnimalRepository, get_position: GetPositionHandler) -> void:
	_animals = animals
	_get_position = get_position


func are_friends(one: AnimalData, other: AnimalData) -> bool:
	return one.type.walks_together and one.type.side == other.type.side


## Contra quién tiene que ir para ayudar a alguien. 0 = nadie lo necesita.
func whom_to_fight(id: int) -> int:
	var animal := _animals.get_animal(id)
	var trusts := animal.feeling_for_explorers() == Feeling.Kind.GREETS
	for other in _animals.ids():
		if other == id or _distance(id, other) > HELPS_FROM:
			continue
		var near := _animals.get_animal(other)
		if near.rival != 0 and are_friends(animal, near) and _would_face(animal, near.rival):
			return near.rival
		if trusts and near.mood == Mood.Kind.CHASING and near.target in _animals.explorers and _would_face(animal, other):
			return other
	return 0


## Quién se pone del lado del explorador en una pelea contra estos: el más cercano de los que confían en él y no les
## escapan. 0 = nadie.
func ally_against(foes: Array[int], explorer_id: int) -> int:
	var found := 0
	for id in _animals.ids():
		var animal := _animals.get_animal(id)
		var is_willing := id not in foes and animal.feeling_for_explorers() == Feeling.Kind.GREETS \
			and foes.all(func(foe: int) -> bool: return _would_face(animal, foe))
		if is_willing and _distance(id, explorer_id) <= JOINS_FROM \
				and (found == 0 or _distance(id, explorer_id) < _distance(found, explorer_id)):
			found = id
	return found


## Si el otro, con los suyos al lado, es demasiado para él y los que lo acompañan.
func is_outmatched(id: int, other: int) -> bool:
	return _strength(other) > _strength(id) * TOO_STRONG


func _would_face(animal: AnimalData, other: int) -> bool:
	return _animals.has_animal(other) and Feeling.between(animal.type, _animals.get_animal(other).type) \
		not in [Feeling.Kind.AVOIDS, Feeling.Kind.IGNORES]


func _strength(id: int) -> int:
	var animal := _animals.get_animal(id)
	var total := animal.type.health
	for other in _animals.ids():
		var near := _animals.get_animal(other)
		if other != id and are_friends(animal, near) and near.type.temper != Temper.Kind.FLEES \
				and _distance(id, other) <= BESIDE:
			total += near.type.health
	return total


func _distance(one: int, other: int) -> float:
	return _get_position.handle(one).distance_to(_get_position.handle(other))
