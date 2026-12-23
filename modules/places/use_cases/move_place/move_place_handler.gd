class_name MovePlaceHandler
extends RefCounted
## Un lugar que cambia de posición: alguien con quien se puede hablar y que camina.

var _places: PlaceRepository


func _init(places: PlaceRepository) -> void:
	_places = places


func handle(id: int, position: Vector2) -> void:
	var place := _places.find(id)
	if place != null:
		place.position = position
