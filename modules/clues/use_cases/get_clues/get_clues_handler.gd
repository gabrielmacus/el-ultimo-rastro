class_name GetCluesHandler
extends RefCounted
## Consulta: las pistas que ya se tienen sobre una pregunta.

var _clues: ClueRepository


func _init(clues: ClueRepository) -> void:
	_clues = clues


func handle(question: ClueQuestion) -> Array[ClueType]:
	return _clues.about(question)
