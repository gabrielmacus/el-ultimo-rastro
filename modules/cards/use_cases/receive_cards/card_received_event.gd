class_name CardReceivedEvent
extends GameEvent
## Un explorador recibió una carta sin fabricarla.

var explorer_id: int
var card: CardData


func _init(id: int, received: CardData) -> void:
	explorer_id = id
	card = received
