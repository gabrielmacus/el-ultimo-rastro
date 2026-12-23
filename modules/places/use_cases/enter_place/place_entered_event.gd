class_name PlaceEnteredEvent
extends GameEvent
## Un explorador entró a un lugar.

var explorer_id: int
var place: PlaceData


func _init(id: int, entered: PlaceData) -> void:
	explorer_id = id
	place = entered
