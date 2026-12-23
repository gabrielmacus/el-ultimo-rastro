class_name GetRewardHandler
extends RefCounted
## Consulta: las cartas entre las que se puede elegir por haber ganado. Vacío si no hay.

var _encounters: EncounterRepository


func _init(encounters: EncounterRepository) -> void:
	_encounters = encounters


func handle() -> Array[CardType]:
	return _encounters.reward.duplicate()
