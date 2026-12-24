class_name GetSketchesHandler
extends RefCounted
## Consulta: los dibujos de otros que el explorador lleva en el cuaderno.

var _clues: ClueRepository


func _init(clues: ClueRepository) -> void:
	_clues = clues


func handle() -> Array[SketchType]:
	return _clues.sketches.duplicate()
