class_name CardWornOutEvent
extends GameEvent
## Un objeto que se puede arreglar se terminó de gastar.

var explorer_id: int
var card: CardData


func _init(id: int, worn: CardData) -> void:
	explorer_id = id
	card = worn
