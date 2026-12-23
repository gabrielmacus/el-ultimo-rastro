class_name ExplorerJoinedEvent
extends GameEvent
## Un explorador entró al juego con su equipo.

var explorer_id: int
var kit: StartingKit


func _init(id: int, starting_kit: StartingKit) -> void:
	explorer_id = id
	kit = starting_kit
