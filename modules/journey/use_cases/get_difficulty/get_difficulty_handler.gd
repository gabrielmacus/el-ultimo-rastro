class_name GetDifficultyHandler
extends RefCounted
## Consulta: la dificultad de esta partida.

var _journey: JourneyData


func _init(journey: JourneyData) -> void:
	_journey = journey


func handle() -> DifficultyType:
	return _journey.difficulty
