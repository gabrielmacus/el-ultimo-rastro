class_name KnowsLoreHandler
extends RefCounted
## Consulta: si un explorador ya aprendió eso. Lo que no pide saber nada, lo sabe cualquiera.

var _lores: LoreRepository


func _init(lores: LoreRepository) -> void:
	_lores = lores


func handle(explorer_id: int, lore: Lore.Kind) -> bool:
	return _lores.knows(explorer_id, lore)
