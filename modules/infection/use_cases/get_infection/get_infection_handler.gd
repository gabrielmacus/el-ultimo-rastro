class_name GetInfectionHandler
extends RefCounted
## Consulta: cuánto avanzó la infección en un explorador, de 0 a `InfectionRepository.MAXIMUM`.

var _infections: InfectionRepository


func _init(infections: InfectionRepository) -> void:
	_infections = infections


func handle(explorer_id: int) -> int:
	return _infections.level_of(explorer_id)


## Si un remedio todavía la puede bajar.
func can_recede(explorer_id: int) -> bool:
	return _infections.can_recede(explorer_id)
