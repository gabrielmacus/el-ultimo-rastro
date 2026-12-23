class_name PlantSpokeEvent
extends GameEvent
## La planta le habló por primera vez a un explorador.

var explorer_id: int


func _init(id: int) -> void:
	explorer_id = id
