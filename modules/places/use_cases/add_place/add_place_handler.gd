class_name AddPlaceHandler
extends RefCounted
## Un lugar del mapa que se puede visitar. Devuelve su identificador.

var _places: PlaceRepository


func _init(places: PlaceRepository) -> void:
	_places = places


func handle(type: PlaceType, position: Vector2) -> int:
	return _places.add(type, position)
