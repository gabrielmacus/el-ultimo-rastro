class_name InfectionRepository
extends RefCounted
## Cuánto avanzó la infección en cada explorador, con lo que dio la planta en cada paso, y a quiénes ya les habló.

const MAXIMUM := 5   # desde acá no le queda nada para dar
const LEAST := 1     # nunca se va del todo
const HEALTH_COST := 2   # vida máxima que se lleva cada paso

var _gifts: Dictionary[int, Array] = {}
var _tempted: Dictionary[int, bool] = {}
var _rooted: Dictionary[int, bool] = {}
var _began: Dictionary[int, int] = {}   # con cuánta llegó cada uno: hasta ahí no le costó vida


func begin(explorer_id: int, level: int) -> void:
	_began[explorer_id] = level
	for i in level:
		grow(explorer_id, null)


func explorers() -> Array[int]:
	return _began.keys()


func can_recede(explorer_id: int) -> bool:
	return level_of(explorer_id) > mini(LEAST, _began.get(explorer_id, 0))


func level_of(explorer_id: int) -> int:
	return _gifts.get(explorer_id, []).size()


## La vida máxima que cuesta el paso en el que está, o que devuelve al dejarlo.
func cost_of(explorer_id: int) -> int:
	return HEALTH_COST if level_of(explorer_id) > _began.get(explorer_id, 0) else 0


## `gift`: null si creció sola.
func grow(explorer_id: int, gift: CardType) -> void:
	_gifts.get_or_add(explorer_id, [] as Array[CardType]).append(gift)


## Devuelve lo que había dado la planta en ese paso.
func recede(explorer_id: int) -> CardType:
	return _gifts[explorer_id].pop_back()


## Le ganó: quedó enraizado.
func root(explorer_id: int) -> void:
	_rooted[explorer_id] = true


func unroot(explorer_id: int) -> void:
	_rooted.erase(explorer_id)


func is_rooted(explorer_id: int) -> bool:
	return _rooted.has(explorer_id)


func was_tempted(explorer_id: int) -> bool:
	return _tempted.has(explorer_id)


func tempt(explorer_id: int) -> void:
	_tempted[explorer_id] = true
