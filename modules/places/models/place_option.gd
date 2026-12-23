class_name PlaceOption
extends Resource
## Algo que se puede hacer en un lugar: lo que cuesta seguro y lo que puede pasar.

@export var text: String
@export_group("Lo que cuesta")
@export var resources: Dictionary[ResourceType, int] = {}
@export var energy := 0
@export var minutes := 0
## Solo si la tribu de ahí no lo quiere lejos.
@export var needs_welcome := false
@export_group("Lo que puede pasar")
## Si se dice antes de elegir lo que se va a ganar. En una historia, mejor que no.
@export var tells_gains := true
## Pasa una sola. Con más de una, no se sabe cuál.
@export var outcomes: Array[PlaceOutcome] = []


func is_risky() -> bool:
	return outcomes.size() > 1
