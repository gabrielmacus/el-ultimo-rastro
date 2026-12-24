class_name SourceRepository
extends RefCounted
## Todo lo que se puede juntar en el mapa, por su identificador.

var _sources: Dictionary[int, SourceData] = {}
var _last_id := 0


func add(source: SourceData) -> int:
	_last_id += 1
	_sources[_last_id] = source
	return _last_id


func has_source(id: int) -> bool:
	return _sources.has(id)


func get_source(id: int) -> SourceData:
	return _sources[id]


func remove(id: int) -> void:
	_sources.erase(id)


func clear() -> void:
	_sources.clear()


## Todas las que están a esa distancia de su centro o, si son anchas, a `from_edge` de su borde.
func within(position: Vector2, reach: float, from_edge: float) -> Array[int]:
	return _sources.keys().filter(func(id: int) -> bool:
		return _sources[id].position.distance_to(position) <= maxf(reach, _sources[id].width + from_edge))


## La más cercana a esa distancia de su centro o, si es ancha, a `from_edge` de su borde, o 0 si no hay ninguna.
func nearest(position: Vector2, reach: float, from_edge: float) -> int:
	var nearest_id := 0
	var shortest := 0.0
	for id in _sources:
		var distance := _sources[id].position.distance_to(position) - maxf(reach, _sources[id].width + from_edge)
		if distance <= shortest:
			shortest = distance
			nearest_id = id
	return nearest_id
