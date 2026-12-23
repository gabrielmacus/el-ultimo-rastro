class_name OptionChosenEvent
extends GameEvent
## Un explorador hizo algo en un lugar, y pasó esto.

var explorer_id: int
var place: PlaceData
var option: PlaceOption
var outcome: PlaceOutcome


func _init(id: int, where: PlaceData, chosen: PlaceOption, result: PlaceOutcome) -> void:
	explorer_id = id
	place = where
	option = chosen
	outcome = result
