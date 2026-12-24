class_name ChooseDifficultyHandler
extends RefCounted
## Elegir la dificultad, al empezar.

var _journey: JourneyData


func _init(journey: JourneyData) -> void:
	_journey = journey


func handle(difficulty: DifficultyType) -> void:
	_journey.difficulty = difficulty
