class_name StatusLeftEvent
extends GameEvent
## A alguien le quedó encima un estado: por una carta o por la jugada del animal.

var actor_id: int
var type: StatusType
var amount: int


func _init(id: int, status: StatusType, how_much: int) -> void:
	actor_id = id
	type = status
	amount = how_much
