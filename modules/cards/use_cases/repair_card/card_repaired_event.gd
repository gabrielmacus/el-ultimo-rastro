class_name CardRepairedEvent
extends GameEvent
## Un explorador arregló un objeto, y gastó lo que dice su ficha.

var explorer_id: int
var type: CardType


func _init(id: int, repaired: CardType) -> void:
	explorer_id = id
	type = repaired
