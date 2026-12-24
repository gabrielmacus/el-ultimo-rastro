class_name InfectionRepository
extends RefCounted
## Cuánto avanzó la infección en cada explorador, con lo que dio la planta en cada paso, y a quiénes ya les habló.

const MAXIMUM := 5   # desde acá no le queda nada para dar

var _gifts: Dictionary[int, Array] = {}
var _tempted: Dictionary[int, bool] = {}
var _least: Dictionary[int, int] = {}   # con cuánta llegó cada uno: de ahí no baja


func begin(explorer_id: int, level: int) -> void:
	_least[explorer_id] = level
	for i in level:
		grow(explorer_id, null)


func explorers() -> Array[int]:
	return _least.keys()


func can_recede(explorer_id: int) -> bool:
	return level_of(explorer_id) > _least.get(explorer_id, 0)


func level_of(explorer_id: int) -> int:
	return _gifts.get(explorer_id, []).size()


## `gift`: null si creció sola.
func grow(explorer_id: int, gift: CardType) -> void:
	_gifts.get_or_add(explorer_id, [] as Array[CardType]).append(gift)


## Devuelve lo que había dado la planta en ese paso.
func recede(explorer_id: int) -> CardType:
	return _gifts[explorer_id].pop_back()


func was_tempted(explorer_id: int) -> bool:
	return _tempted.has(explorer_id)


func tempt(explorer_id: int) -> void:
	_tempted[explorer_id] = true
