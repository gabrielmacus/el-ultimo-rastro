class_name CardSwappedEvent
extends GameEvent
## Un explorador dejó una carta de la mano y sacó otra.

var explorer_id: int
var card: CardData   # la que dejó


func _init(id: int, left: CardData) -> void:
	explorer_id = id
	card = left
