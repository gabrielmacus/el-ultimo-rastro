class_name ClashDecidedEvent
extends GameEvent
## En una pelea entre dos que no son exploradores viene el último golpe: ya se sabe quién cae.

var winner_id: int
var loser_id: int


func _init(winner: int, loser: int) -> void:
	winner_id = winner
	loser_id = loser
