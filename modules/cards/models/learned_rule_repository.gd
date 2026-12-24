class_name LearnedRuleRepository
extends RefCounted
## De qué cartas ya descubrió cada explorador cuándo rinden más. No se pierde al cambiar de zona ni al caer.

var _learned: Dictionary[int, Array] = {}


## Falso si ya lo sabía.
func add(explorer_id: int, card_id: StringName) -> bool:
	if has(explorer_id, card_id):
		return false
	_learned.get_or_add(explorer_id, [] as Array[StringName]).append(card_id)
	return true


func has(explorer_id: int, card_id: StringName) -> bool:
	return card_id in _learned.get(explorer_id, [] as Array[StringName])
