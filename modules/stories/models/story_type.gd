class_name StoryType
extends Resource
## Ficha de una historia: sus pasos. Empieza por el primero, y lo que se elige en cada uno dice cuál sigue.

@export var title: String
@export var steps: Array[StoryStep] = []


func find(id: StringName) -> StoryStep:
	for step in steps:
		if step.id == id:
			return step
	return null
