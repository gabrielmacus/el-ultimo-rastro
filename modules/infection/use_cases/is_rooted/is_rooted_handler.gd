class_name IsRootedHandler
extends RefCounted
## Consulta: si un explorador quedó enraizado.

var _infections: InfectionRepository


func _init(infections: InfectionRepository) -> void:
	_infections = infections


func handle(explorer_id: int) -> bool:
	return _infections.is_rooted(explorer_id)
