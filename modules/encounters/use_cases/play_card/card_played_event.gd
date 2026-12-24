class_name CardPlayedEvent
extends GameEvent
## Un explorador jugó una carta.

var explorer_id: int
var card: CardData
var is_counter: bool   # era su momento: rindió más
var target_id: int   # 0 = no va contra uno en particular
var was_worn: bool   # ya estaba sin filo antes de este golpe
var for_id: int   # a quién cuida; 0 = al explorador


func _init(id: int, played: CardData, at_its_moment: bool, against_id := 0, helped_id := 0) -> void:
	explorer_id = id
	card = played
	was_worn = played.is_worn_out()
	is_counter = at_its_moment
	target_id = against_id
	for_id = helped_id
