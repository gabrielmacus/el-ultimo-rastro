class_name StoryPersonAppearedEvent
extends GameEvent
## Alguien de una historia espera en el mapa.

var place_id: int
var person: PersonType
var position: Vector2


func _init(id: int, who: PersonType, at: Vector2) -> void:
	place_id = id
	person = who
	position = at
