class_name GetGuardsHandler
extends RefCounted
## Consulta: los que cuidan el paso a la otra zona y siguen en pie.

var _tribes: TribeRepository


func _init(tribes: TribeRepository) -> void:
	_tribes = tribes


func handle() -> Array[int]:
	return _tribes.guards
