class_name ClueRepository
extends RefCounted
## Las pistas que el explorador encontró, en orden. Van con él de zona en zona.

var found: Array[ClueType] = []


func about(question: ClueQuestion) -> Array[ClueType]:
	return found.filter(func(clue: ClueType) -> bool: return clue.question == question)
