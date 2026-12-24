class_name KnowsRuleHandler
extends RefCounted
## Consulta: si un explorador ya descubrió cuándo rinde más una carta.

var _learned: LearnedRuleRepository


func _init(learned: LearnedRuleRepository) -> void:
	_learned = learned


func handle(explorer_id: int, type: CardType) -> bool:
	return _learned.has(explorer_id, type.id)
