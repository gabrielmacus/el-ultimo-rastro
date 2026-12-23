class_name ClashEndedEvent
extends GameEvent
## Dos que no son exploradores terminaron de pelear: uno quedó en pie, y el otro cayó y dejó algo.

var winner_id: int
var loser_id: int
var dropped: ResourceSourceType   # null = nada
var position: Vector2


func _init(winner: int, loser: int, left: ResourceSourceType, at: Vector2) -> void:
	winner_id = winner
	loser_id = loser
	dropped = left
	position = at
