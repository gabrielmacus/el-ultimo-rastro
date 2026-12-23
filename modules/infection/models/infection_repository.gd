class_name InfectionRepository
extends RefCounted
## Las raíces de cada explorador, con lo que dio cada una, y a quiénes ya les habló la planta.

const MAXIMUM := 5   # desde acá no le queda nada para dar

var _gifts: Dictionary[int, Array] = {}
var _tempted: Dictionary[int, bool] = {}


func level_of(explorer_id: int) -> int:
	return _gifts.get(explorer_id, []).size()


func grow(explorer_id: int, gift: CardType) -> void:
	_gifts.get_or_add(explorer_id, [] as Array[CardType]).append(gift)


## Devuelve lo que había dado la raíz que se fue.
func recede(explorer_id: int) -> CardType:
	return _gifts[explorer_id].pop_back()


func was_tempted(explorer_id: int) -> bool:
	return _tempted.has(explorer_id)


func tempt(explorer_id: int) -> void:
	_tempted[explorer_id] = true
