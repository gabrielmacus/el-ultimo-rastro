class_name DwellerStirredEvent
extends GameEvent
## Uno de los que viven adentro de una ruina despertó por lo que pasó en ella, o volvió a su lugar a dormir.

var id: int
var is_awake: bool


func _init(actor_id: int, awake: bool) -> void:
	id = actor_id
	is_awake = awake
