class_name FindPlaceHandler
extends RefCounted
## Consulta: un lugar, por su identificador. Null si ya no está.

var _places: PlaceRepository


func _init(places: PlaceRepository) -> void:
	_places = places


func handle(id: int) -> PlaceData:
	return _places.find(id)
