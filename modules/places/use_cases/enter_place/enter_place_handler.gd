class_name EnterPlaceHandler
extends RefCounted
## Un explorador se acerca a un lugar a ver qué hay.

var _places: PlaceRepository


func _init(places: PlaceRepository) -> void:
	_places = places


func handle(explorer_id: int, place_id: int) -> void:
	var place := _places.find(place_id)
	if place == null or _places.current != null:
		return
	_places.current = place
	_places.visitor_id = explorer_id
	_places.outcome = null
	EventBus.publish(PlaceEnteredEvent.new(explorer_id, place))
