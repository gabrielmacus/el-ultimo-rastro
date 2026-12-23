class_name IsAnsweredHandler
extends RefCounted
## Consulta: si las pistas alcanzan para responder una pregunta.

var _clues: ClueRepository


func _init(clues: ClueRepository) -> void:
	_clues = clues


func handle(question: ClueQuestion) -> bool:
	return _clues.about(question).size() >= question.needed
