class_name EnterPlaceHandler
extends RefCounted
## Un explorador se acerca a un lugar a ver qué hay.

var _places: PlaceRepository
var _find_place: FindPlaceHandler


func _init(places: PlaceRepository, find_place: FindPlaceHandler) -> void:
	_places = places
	_find_place = find_place


func handle(explorer_id: int, position: Vector2) -> void:
	var place := _find_place.handle(position)
	if place == null or _places.current != null:
		return
	_places.current = place
	_places.visitor_id = explorer_id
	_places.outcome = null
	EventBus.publish(PlaceEnteredEvent.new(explorer_id, place))
