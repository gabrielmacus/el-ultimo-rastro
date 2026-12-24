class_name ClueRepository
extends RefCounted
## Las pistas que el explorador encontró, en orden. Van con él de zona en zona.

var found: Array[ClueType] = []
var sketches: Array[SketchType] = []   # dibujos de otros, sin repetir


func keep_sketch(sketch: SketchType) -> void:
	if sketch != null and sketch not in sketches:
		sketches.append(sketch)


func about(question: ClueQuestion) -> Array[ClueType]:
	return found.filter(func(clue: ClueType) -> bool: return clue.question == question)
