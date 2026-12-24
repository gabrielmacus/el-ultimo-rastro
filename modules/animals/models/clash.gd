class_name Clash
extends RefCounted
## La pelea en el mapa entre dos que no son exploradores: dura un rato, uno queda en pie y el otro cae dejando algo.
## Los suyos se pueden sumar: cada uno que ayuda tiene al otro como rival, y pesa a favor.

const REACH := 1.3   # metros
const APART := 3.0   # metros: se plantan a un salto uno del otro
const IN_PLACE := 0.2   # metros
const LAST_BLOW := 2.8   # segundos antes del final: desde ahí ya se sabe quién cae
const SECONDS := 8.0
const CIRCLES_AT := 4.0   # segundos: entre un choque y otro, a veces cambian de lado caminando alrededor
const CIRCLES_FOR := 1.3
const CIRCLES := 0.6   # qué tan seguido pasa
const EATS_MINUTES := 45.0   # del juego
const FULL_MINUTES := 180.0   # sin buscar a un explorador, después de comer
const QUIET_MINUTES := 240.0   # entre una y la siguiente

var _animals: AnimalRepository
var _get_health: GetHealthHandler
var _random: RandomNumberGenerator


func _init(animals: AnimalRepository, get_health: GetHealthHandler, random: RandomNumberGenerator) -> void:
	_animals = animals
	_get_health = get_health
	_random = random


func start(one: int, other: int, now: float) -> void:
	var circles := _random.randf() < CIRCLES
	for pair: Array in [[one, other], [other, one]]:
		var animal := _animals.get_animal(pair[0] as int)
		animal.rival = pair[1]
		animal.mood = Mood.Kind.CLASHING
		animal.busy_for = 0
		animal.is_beaten = false
		animal.stands = Vector2.ZERO
		animal.circles = circles
	_animals.quiet_until = now + QUIET_MINUTES


## Los segundos que llevan peleando esos dos: los cuenta uno solo.
func seconds(id: int, animal: AnimalData) -> float:
	return _animals.get_animal(mini(id, animal.rival)).busy_for


func stop(id: int) -> void:
	for one: int in _against(id) + [id]:
		_animals.get_animal(one).rival = 0
		_animals.get_animal(one).is_beaten = false


func forget_if_gone(animal: AnimalData) -> void:
	if animal.rival != 0 and not _animals.has_animal(animal.rival):
		animal.rival = 0
		animal.is_beaten = false


## El tiempo lo cuenta uno solo de los dos. Un poco antes del final se sabe quién cae, para que se vea el golpe que lo tumba.
## Si al que cayó lo estaban ayudando, el que ganó sigue contra ellos.
func finish_if_over(id: int, animal: AnimalData, place: Vector2, now: float) -> void:
	if id > animal.rival or animal.busy_for < SECONDS - LAST_BLOW or _animals.get_animal(animal.rival).rival != id:
		return
	if animal.busy_for < SECONDS:
		_decide(id, animal.rival)
		return
	_decide(id, animal.rival)
	var loser := id if animal.is_beaten else animal.rival
	var winner := animal.rival if animal.is_beaten else id
	var helpers := _against(winner)
	helpers.erase(loser)
	var dropped := drop(_animals.get_animal(loser).type)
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


# Cuanta más vida les queda entre todos a los de un lado, más chance de quedar en pie
func _decide(one: int, other: int) -> void:
	if _animals.get_animal(one).is_beaten or _animals.get_animal(other).is_beaten:
		return
	var strength := _strength(_against(other))
	var is_one_up := _random.randf() * (strength + _strength(_against(one))) < strength
	_animals.get_animal(other if is_one_up else one).is_beaten = true
	EventBus.publish(ClashDecidedEvent.new(one if is_one_up else other, other if is_one_up else one))


# Los que están peleando contra uno
func _against(id: int) -> Array[int]:
	return _animals.ids().filter(func(other: int) -> bool: return _animals.get_animal(other).rival == id)


func _strength(ids: Array[int]) -> int:
	var total := 0
	for id in ids:
		total += _get_health.handle(id)
	return total


## Lo que deja el que cae.
static func drop(type: AnimalType) -> ResourceSourceType:
	if type.loot.is_empty():
		return null
	var dropped := ResourceSourceType.new()
	dropped.resource = type.loot.keys()[0]
	dropped.amount = type.loot[dropped.resource]
	dropped.belongs_to = type.side
	dropped.minutes = 5
	dropped.verb = "Levantar lo que quedó"
	return dropped
