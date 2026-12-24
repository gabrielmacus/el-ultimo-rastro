class_name LoreRepository
extends RefCounted
## Lo que aprendió cada explorador.

var _known: Dictionary[int, Array] = {}


func knows(explorer_id: int, lore: Lore.Kind) -> bool:
	return lore == Lore.Kind.NONE or lore in _known.get(explorer_id, [])


func add(explorer_id: int, lore: Lore.Kind) -> void:
	if not _known.has(explorer_id):
		_known[explorer_id] = []
	_known[explorer_id].append(lore)
