class_name TalkData
extends RefCounted
## Una conversación con una tribu: lo que ofrecen y cuánta paciencia les queda.

const PATIENCE := 3

var trades: Array[TradeType] = []
var patience := PATIENCE


func _init(offered: Array[TradeType]) -> void:
	trades = offered
