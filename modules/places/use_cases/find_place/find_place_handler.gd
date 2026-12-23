class_name FindPlaceHandler
extends RefCounted
## Consulta: el lugar que se puede visitar desde una posición. Null si no hay ninguno cerca.

const REACH := 3.0   # metros

var _places: PlaceRepository


func _init(places: PlaceRepository) -> void:
	_places = places


func handle(position: Vector2) -> PlaceData:
	return _places.nearest(position, REACH)
