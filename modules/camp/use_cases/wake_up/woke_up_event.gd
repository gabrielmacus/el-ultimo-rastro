class_name WokeUpEvent
extends GameEvent
## Después de perder un encuentro, el grupo despertó en su campamento (o donde empezó, si nunca armó uno).

var position: Vector2   # metros


func _init(at: Vector2) -> void:
	position = at
