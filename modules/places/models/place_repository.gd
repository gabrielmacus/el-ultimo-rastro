class_name PlaceRepository
extends RefCounted
## Los lugares donde todavía se puede hacer algo, y el que se está visitando.

var current: PlaceData   # null = nadie está en ninguno
var visitor_id: int
var outcome: PlaceOutcome   # lo que pasó en este, si ya se eligió

var _places: Array[PlaceData] = []
var _next_id := 1


func add(type: PlaceType, position: Vector2) -> int:
	_places.append(PlaceData.new(_next_id, type, position))
	_next_id += 1
	return _next_id - 1


func remove(place: PlaceData) -> void:
	_places.erase(place)


func clear() -> void:
	_places.clear()


func nearest(position: Vector2, reach: float) -> PlaceData:
	var found: PlaceData = null
	for place in _places:
		var distance := place.position.distance_to(position)
		if distance <= reach:
			reach = distance
			found = place
	return found


func find(id: int) -> PlaceData:
	for place in _places:
		if place.id == id:
			return place
	return null
