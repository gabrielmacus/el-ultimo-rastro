class_name RuleLearnedEvent
extends GameEvent
## Un explorador descubrió cuándo rinde más una carta.

var explorer_id: int
var type: CardType


func _init(id: int, card_type: CardType) -> void:
	explorer_id = id
	type = card_type
