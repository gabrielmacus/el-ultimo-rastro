class_name HasSpokenHandler
extends RefCounted
## Consulta: si la planta ya le habló a un explorador.

var _infections: InfectionRepository


func _init(infections: InfectionRepository) -> void:
	_infections = infections


func handle(explorer_id: int) -> bool:
	return _infections.was_tempted(explorer_id)
