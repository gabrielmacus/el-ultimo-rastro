class_name NextClueHandler
extends RefCounted
## Consulta: cuál de estas pistas se encontraría ahora. Es una que falte, de la pregunta más atrasada; si da igual, la que
## está primero. Null si ya están todas.

var _clues: ClueRepository


func _init(clues: ClueRepository) -> void:
	_clues = clues


func handle(candidates: Array[ClueType]) -> ClueType:
	var next: ClueType = null
	var fewest := INF
	for clue in candidates:
		var known := _clues.about(clue.question).size()
		if clue not in _clues.found and known < fewest:
			fewest = known
			next = clue
	return next
