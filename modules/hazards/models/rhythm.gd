class_name Rhythm
extends RefCounted
## Lo que va pasando a lo largo de los recorridos posibles de una zona. Dice dónde entra un peligro más y dónde ya sobra: después de
## algo fuerte deja calma, no repite la misma sorpresa dos veces seguidas, y solo pide algo donde hace rato que no pasa nada.

var _type: RhythmType
var _routes: Array[PackedVector2Array] = []
var _beats: Array[BeatData] = []
var _metres: Dictionary[BeatData, PackedFloat32Array] = {}   # en qué metro de cada recorrido está cada cosa


func _init(type: RhythmType, routes: Array[PackedVector2Array], beats: Array[BeatData]) -> void:
	_type = type
	_routes = routes
	for beat in beats:
		add(beat)


func add(beat: BeatData) -> void:
	_beats.append(beat)
	_metres[beat] = PackedFloat32Array(_routes.map(func(route: PackedVector2Array) -> float: return _metres_at(route, beat.position)))


## Si ahí no corta la calma de otro peligro ni repite al anterior o al siguiente, en ningún recorrido.
func allows(kind: StringName, place: Vector2) -> bool:
	for i in _routes.size():
		var here := _metres_at(_routes[i], place)
		if here < 0:
			continue
		var before := -INF
		var after := INF
		var same_before := false
		var same_after := false
		for beat in _beats:
			var there := _metres[beat][i]
			if there < 0 or not beat.is_threat:
				continue
			if absf(there - here) < _type.calm:
				return false
			if there < here and there > before:
				before = there
				same_before = beat.kind == kind
			elif there > here and there < after:
				after = there
				same_after = beat.kind == kind
		if same_before or same_after:
			return false
	return true


## Cuántos metros aburridos parte en dos lo que se ponga ahí, sumando los recorridos. 0 = ahí no hace falta nada.
func wants(place: Vector2) -> float:
	var total := 0.0
	for i in _routes.size():
		var here := _metres_at(_routes[i], place)
		if here < 0:
			continue
		var before := 0.0
		var after := _length(_routes[i])
		for beat in _beats:
			var there := _metres[beat][i]
			if there >= 0 and there <= here:
				before = maxf(before, there)
			elif there > here:
				after = minf(after, there)
		if after - before > _type.dull:
			total += minf(here - before, after - here)
	return total


## En qué metro de cada recorrido pasa cada cosa, en orden.
func along(route: PackedVector2Array) -> PackedFloat32Array:
	var found := PackedFloat32Array()
	for beat in _beats:
		var there := _metres_at(route, beat.position)
		if there >= 0:
			found.append(there)
	found.sort()
	return found


# A cuántos metros del comienzo se le pasa más cerca. -1 si no se lo nota
func _metres_at(route: PackedVector2Array, place: Vector2) -> float:
	var nearest := _type.notices_from
	var found := -1.0
	var walked := 0.0
	for i in route.size():
		if i > 0:
			walked += route[i - 1].distance_to(route[i])
		var far := route[i].distance_to(place)
		if far < nearest:
			nearest = far
			found = walked
	return found


func _length(route: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, route.size()):
		total += route[i - 1].distance_to(route[i])
	return total
