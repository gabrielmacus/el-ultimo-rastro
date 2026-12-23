class_name RemovePlaceHandler
extends RefCounted
## Un lugar que ya no se puede visitar.

var _places: PlaceRepository


func _init(places: PlaceRepository) -> void:
	_places = places


func handle(id: int) -> void:
	_places.remove(_places.find(id))
