class_name OfferPlacesHandler
extends RefCounted
## Consulta: los lugares que se pueden visitar, y la gente con quien se puede hablar, desde una posición.

const KIND := &"place"
const REACH := 3.0   # metros

var _places: PlaceRepository


func _init(places: PlaceRepository) -> void:
	_places = places


func handle(position: Vector2) -> Array[TargetData]:
	var found: Array[TargetData] = []
	for place in _places.within(position, REACH):
		found.append(TargetData.new(KIND, place.id, place.position))
	return found
