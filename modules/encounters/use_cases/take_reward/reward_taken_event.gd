class_name RewardTakenEvent
extends GameEvent
## Un explorador eligió su carta por haber ganado.

var explorer_id: int
var type: CardType


func _init(id: int, chosen: CardType) -> void:
	explorer_id = id
	type = chosen
