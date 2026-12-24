class_name FindWayHandler
extends RefCounted
## Consulta: hasta dónde caminar derecho, desde un lugar, para llegar a otro rodeando lo que haya en el medio.

const CLOSE := 2.0   # metros

var _grid: WalkGrid
var _insides: Dictionary[Rect2, FindWayHandler] = {}   # los lugares aparte, como una ruina por dentro


func _init(grid: WalkGrid) -> void:
	_grid = grid


## Un lugar aparte del mapa donde también se camina. Si cambió, se vuelve a abrir.
func open_inside(area: Rect2, map: MapData) -> void:
	var grid := WalkGrid.new()
	grid.open(map)
	_insides[area] = FindWayHandler.new(grid)


func forget_insides() -> void:
	_insides.clear()


func handle(from: Vector2, to: Vector2) -> Vector2:
	for area in _insides:
		if area.has_point(from):
			return _insides[area].handle(from - area.position, to - area.position) + area.position
	if _grid.is_clear(from, to):
		return to
	var way := _grid.way(from, to)
	# Pegado a algo no hay punto libre: desde cerca, se arrima y listo
	if way.size() <= 1 or (from.distance_to(to) < CLOSE and not _grid.is_clear(to, to + Vector2(0.01, 0))):
		return to
	# El punto más lejano al que se llega derecho: así corta las esquinas en vez de ir en escalera
	for i in range(way.size() - 1, 0, -1):
		if _grid.is_clear(from, way[i]):
			return way[i]
	return way[1]


func is_clear(from: Vector2, to: Vector2) -> bool:
	for area in _insides:
		if area.has_point(from):
			return _insides[area].is_clear(from - area.position, to - area.position)
	return _grid.is_clear(from, to)
