class_name ZoneRepeatedEvent
extends GameEvent
## Se vuelve a empezar la misma zona, en otro mapa.

var zone: int


func _init(repeated: int) -> void:
	zone = repeated
