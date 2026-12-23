class_name LeavePlaceHandler
extends RefCounted
## Irse de un lugar, se haya elegido algo o no.

var _places: PlaceRepository


func _init(places: PlaceRepository) -> void:
	_places = places


func handle() -> void:
	var place := _places.current
	if place == null:
		return
	_places.current = null
	EventBus.publish(PlaceLeftEvent.new(_places.visitor_id, place, _places.outcome))
