class_name RunSpasmsHandler
extends RefCounted
## Con la infección avanzada, cada tanto un espasmo lo frena un instante al caminar. Nunca donde lo puede perder: ni si alguien lo busca,
## ni atrapado, ni adentro de una ruina. Tampoco en una pelea, que frena el mapa.

const FROM := 3        # desde qué paso
const LASTS := 0.7     # segundos
const EVERY: Array[float] = [60.0, 45.0, 32.0]   # segundos caminando entre uno y otro, desde ese paso
const SPREAD := 0.25   # cuánto varían

var _infections: InfectionRepository
var _get_condition: GetConditionHandler
var _is_hunted: IsHuntedHandler
var _random: RandomNumberGenerator
var _walked: Dictionary[int, float] = {}   # segundos que caminó cada uno desde el último
var _waits: Dictionary[int, float] = {}    # y qué parte de lo que corresponde espera esta vez
var _left: Dictionary[int, float] = {}     # lo que le falta al que tiene uno
var _sheltered: Dictionary[int, bool] = {}


func _init(
	infections: InfectionRepository, get_condition: GetConditionHandler, is_hunted: IsHuntedHandler, random: RandomNumberGenerator
) -> void:
	_infections = infections
	_get_condition = get_condition
	_is_hunted = is_hunted
	_random = random


func shelter(explorer_id: int, is_inside: bool) -> void:
	_sheltered[explorer_id] = is_inside


func handle(explorer_id: int, delta: float) -> void:
	if _left.has(explorer_id):
		_left[explorer_id] -= delta
		if _left[explorer_id] <= 0:
			_left.erase(explorer_id)
			EventBus.publish(SpasmEvent.new(explorer_id, false))
		return
	var level := _infections.level_of(explorer_id)
	if level < FROM or not _get_condition.is_walking(explorer_id):
		return
	if _sheltered.get(explorer_id, false) or _get_condition.is_held(explorer_id) or _is_hunted.handle(explorer_id):
		return
	_walked[explorer_id] = _walked.get(explorer_id, 0.0) + delta
	if _walked[explorer_id] < EVERY[mini(level - FROM, EVERY.size() - 1)] * _waits.get(explorer_id, 1.0):
		return
	_walked[explorer_id] = 0
	_waits[explorer_id] = _random.randf_range(1 - SPREAD, 1 + SPREAD)
	_left[explorer_id] = LASTS
	EventBus.publish(SpasmEvent.new(explorer_id, true))
