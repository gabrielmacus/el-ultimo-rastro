class_name MapGeneratedEvent
extends GameEvent
## Hay un mapa nuevo.

var map: MapData


func _init(new_map: MapData) -> void:
	map = new_map
