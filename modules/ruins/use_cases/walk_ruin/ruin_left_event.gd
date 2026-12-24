class_name RuinLeftEvent
extends GameEvent
## Un explorador salió de una ruina. Recién ahora lo que sacó es suyo.

var explorer_id: int
var ruin: RuinData
var resources: Dictionary[ResourceType, int]
var cards: Array[CardType]
var was_thrown_out: bool   # salió a la rastra, y dejó todo adentro


func _init(
		id: int, left: RuinData, brought: Dictionary[ResourceType, int], brought_cards: Array[CardType], is_hurt: bool,
) -> void:
	explorer_id = id
	ruin = left
	resources = brought
	cards = brought_cards
	was_thrown_out = is_hurt
