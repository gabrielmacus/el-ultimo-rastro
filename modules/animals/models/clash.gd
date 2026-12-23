class_name Clash
extends RefCounted
## La pelea en el mapa entre dos que no son exploradores: dura un rato, uno queda en pie y el otro cae dejando algo.
## Los suyos se pueden sumar: cada uno que ayuda tiene al otro como rival, y pesa a favor.

const REACH := 1.3   # metros
const SECONDS := 5.0
const EATS_MINUTES := 45.0   # del juego
const FULL_MINUTES := 180.0   # sin buscar a un explorador, después de comer
const QUIET_MINUTES := 240.0   # entre una y la siguiente

var _animals: AnimalRepository
var _random: RandomNumberGenerator


func _init(animals: AnimalRepository, random: RandomNumberGenerator) -> void:
	_animals = animals
	_random = random


func start(one: int, other: int, now: float) -> void:
	for pair: Array in [[one, other], [other, one]]:
		var animal := _animals.get_animal(pair[0] as int)
		animal.rival = pair[1]
		animal.mood = Mood.Kind.CLASHING
		animal.busy_for = 0
	_animals.quiet_until = now + QUIET_MINUTES


func stop(id: int) -> void:
	_animals.get_animal(id).rival = 0
	for other in _against(id):
		_animals.get_animal(other).rival = 0


func forget_if_gone(animal: AnimalData) -> void:
	if animal.rival != 0 and not _animals.has_animal(animal.rival):
		animal.rival = 0


## El tiempo lo cuenta uno solo de los dos. Cuanto más aguante suma cada lado, más chance de quedar en pie. Si al que cayó
## lo estaban ayudando, el que ganó sigue contra ellos.
func finish_if_over(id: int, animal: AnimalData, place: Vector2, now: float) -> void:
	if id > animal.rival or animal.busy_for < SECONDS or _animals.get_animal(animal.rival).rival != id:
		return
	var winner := id
	var loser := animal.rival
	var strength := _strength(_against(loser))
	if _random.randf() * (strength + _strength(_against(id))) >= strength:
		winner = loser
		loser = id
	var helpers := _against(winner)
	helpers.erase(loser)
	var dropped := _drop(_animals.get_animal(loser).type)
	stop(loser)
	_animals.get_animal(winner).rival = 0
	_animals.remove(loser)
	if not helpers.is_empty():
		start(winner, helpers[0], now)
	elif _animals.get_animal(winner).type.eats_prey:
		_animals.get_animal(winner).eats_until = now + EATS_MINUTES
		_animals.get_animal(winner).calm_until = now + FULL_MINUTES
	EventBus.publish(ClashEndedEvent.new(winner, loser, dropped, place))
	EventBus.publish(AnimalLeftEvent.new(loser))


# Los que están peleando contra uno
func _against(id: int) -> Array[int]:
	return _animals.ids().filter(func(other: int) -> bool: return _animals.get_animal(other).rival == id)


func _strength(ids: Array[int]) -> int:
	var total := 0
	for id in ids:
		total += _animals.get_animal(id).type.health
	return total


func _drop(type: AnimalType) -> ResourceSourceType:
	if type.loot.is_empty():
		return null
	var dropped := ResourceSourceType.new()
	dropped.resource = type.loot.keys()[0]
	dropped.amount = type.loot[dropped.resource]
	dropped.belongs_to = type.side
	dropped.minutes = 5
	dropped.verb = "Levantar lo que quedó"
	return dropped
