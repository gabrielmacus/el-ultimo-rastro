class_name ZoneArea
extends RefCounted
## Un rincón de la zona: dónde está, de qué tipo es y a cuáles se pasa desde acá.

var center: Vector2   # metros
var type: AreaType
var links: Array[ZoneArea] = []
var is_by_water := false
var is_taken := false   # ya tiene su lugar único


func _init(area_center: Vector2) -> void:
	center = area_center


## Cuántos metros hay que caminar, más o menos, para llegar a cada uno pasando de rincón en rincón.
func walks() -> Dictionary[ZoneArea, float]:
	var found: Dictionary[ZoneArea, float] = {self: 0.0}
	var pending: Array[ZoneArea] = [self]
	while not pending.is_empty():
		var area: ZoneArea = pending.pop_front()
		for next in area.links:
			var far := found[area] + area.center.distance_to(next.center)
			if far < found.get(next, INF):
				found[next] = far
				pending.append(next)
	return found


## Cuántos rincones hay que cruzar para llegar a cada uno. Este es 0.
func steps() -> Dictionary[ZoneArea, int]:
	var found: Dictionary[ZoneArea, int] = {self: 0}
	var pending: Array[ZoneArea] = [self]
	while not pending.is_empty():
		var area: ZoneArea = pending.pop_front()
		for next in area.links:
			if not found.has(next):
				found[next] = found[area] + 1
				pending.append(next)
	return found
