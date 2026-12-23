class_name ItemOfferedEvent
extends GameEvent
## Se le ofreció algo a una tribu, y contestó. Si aceptó, el intercambio está hecho.

var explorer_id: int
var trade: TradeType
var answer: TradeAnswer.Kind


func _init(id: int, wanted: TradeType, their_answer: TradeAnswer.Kind) -> void:
	explorer_id = id
	trade = wanted
	answer = their_answer
