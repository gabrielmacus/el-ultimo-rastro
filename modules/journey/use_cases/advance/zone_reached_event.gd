class_name ZoneReachedEvent
extends GameEvent
## Se pasó a otra zona. Lo que se lleva encima va con el explorador; el mapa anterior queda atrás.

var zone: int


func _init(reached: int) -> void:
	zone = reached
