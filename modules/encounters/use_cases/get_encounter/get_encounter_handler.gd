class_name GetEncounterHandler
extends RefCounted
## Consulta: el encuentro en curso, o null. Solo para leer.

var _encounters: EncounterRepository


func _init(encounters: EncounterRepository) -> void:
	_encounters = encounters


func handle() -> EncounterData:
	return _encounters.current
