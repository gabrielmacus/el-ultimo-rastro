class_name PlaceLeftEvent
extends GameEvent
## Un explorador se fue de un lugar.

var explorer_id: int
var place: PlaceData
var outcome: PlaceOutcome   # null = no eligió nada


func _init(id: int, left: PlaceData, result: PlaceOutcome) -> void:
	explorer_id = id
	place = left
	outcome = result
