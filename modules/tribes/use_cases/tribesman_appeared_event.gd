class_name TribesmanAppearedEvent
extends GameEvent
## Alguien de una tribu anda por el mapa.

var id: int
var tribe: TribeType
var attitude: Attitude.Kind
var position: Vector2
var is_resident: bool
var home: Vector2


func _init(
		new_id: int, of_tribe: TribeType, towards_explorers: Attitude.Kind, at: Vector2, lives_here: bool, lives_at: Vector2,
) -> void:
	id = new_id
	tribe = of_tribe
	attitude = towards_explorers
	position = at
	is_resident = lives_here
	home = lives_at
