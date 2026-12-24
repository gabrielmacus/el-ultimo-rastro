class_name ShapeZone
extends RefCounted
## Le da forma a una zona: rincones separados por selva cerrada, unidos por pasos angostos. El río corre entre ellos y los
## senderos salen de donde vive gente. Todas las reglas miran la ficha de cada rincón (`AreaType`), nunca cuál es.

const APART := 19.0         # metros entre los centros de dos rincones
const MARGIN := 12          # metros del borde del mapa
const BEND := 7.0           # cuánto se tuercen sus bordes
const WALL := 5.0           # ancho de la selva que los separa
const MORE_PASSES := 0.3    # de los pasos que no hacen falta para llegar a todos, cuántos quedan igual
const LONG_ENOUGH := 7      # celdas de borde en común para poder pasar de uno a otro
const PASS_HALF_WIDTH := 1.7
const KEPT_FREE := 0.8       # y cuánto de cada lado del medio nunca lo tapa un árbol ni una columna
const TRAIL_HALF_WIDTH := 0.8
const TRAIL_GAPS := 0.28    # cuánto se corta un sendero: es pasto pisado, no una calle
const RIVER_HALF_WIDTH := 1.9
const CROSSING := 60.0      # metros, por lo menos, del comienzo a la salida
const DETOUR := 2.0         # cuántas veces más largo es pasando por el rincón apartado
const ASIDE := 28.0         # metros, por lo menos, del rincón apartado a cada una de las dos puntas

var _map: MapData
var _random: RandomNumberGenerator
var _noise: FastNoiseLite
var _nearest: Dictionary[Vector2i, ZoneArea] = {}
var _second: Dictionary[Vector2i, ZoneArea] = {}
var _depth: Dictionary[Vector2i, float] = {}   # metros hasta el rincón de al lado
var _river: Dictionary[Vector2i, bool] = {}
var _passes: Dictionary[Vector2i, bool] = {}


func handle(map: MapData, types: Array[AreaType], noise: FastNoiseLite, random: RandomNumberGenerator) -> void:
	_map = map
	_noise = noise
	_random = random
	_place_centers()
	_split()
	_run_river()
	_link()
	_name_areas(types)
	_paint()
	_open_passes()
	_tread_trails()


# Repartidos parejo pero no en fila: cada uno es el más alejado de los demás entre varios al azar
func _place_centers() -> void:
	for attempt in 600:
		var spot := Vector2(_random.randf_range(MARGIN, _map.size - MARGIN), _random.randf_range(MARGIN, _map.size - MARGIN))
		if _map.areas.all(func(area: ZoneArea) -> bool: return area.center.distance_to(spot) >= APART):
			_map.areas.append(ZoneArea.new(spot))


func _split() -> void:
	for x in _map.size:
		for y in _map.size:
			var cell := Vector2i(x, y)
			var bent := Vector2(cell) + Vector2(0.5, 0.5) + BEND * Vector2(_noise.get_noise_2d(x, y + 300), _noise.get_noise_2d(x + 300, y))
			var first := INF
			var second := INF
			for area in _map.areas:
				var distance := area.center.distance_to(bent)
				if distance < first:
					second = first
					_second[cell] = _nearest.get(cell)
					first = distance
					_nearest[cell] = area
				elif distance < second:
					second = distance
					_second[cell] = area
			_depth[cell] = second - first


# Va de un lado al otro por donde los rincones se separan
func _run_river() -> void:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(0, 0, _map.size, _map.size)
	grid.update()
	for cell in _depth:
		grid.set_point_weight_scale(cell, 1.0 + minf(_depth[cell], 12.0) * 2)
	var from := Vector2i(0, _random.randi_range(roundi(_map.size * 0.3), roundi(_map.size * 0.7)))
	var to := Vector2i(_map.size - 1, _random.randi_range(roundi(_map.size * 0.3), roundi(_map.size * 0.7)))
	if _random.randf() < 0.5:
		from = Vector2i(from.y, from.x)
		to = Vector2i(to.y, to.x)
	for cell in grid.get_id_path(from, to):
		var wide := RIVER_HALF_WIDTH + _noise.get_noise_2d(cell.x * 2, cell.y * 2 + 700)
		_brush(cell, wide, func(wet: Vector2i) -> void: _river[wet] = true)


# Un paso entre los que se tocan: los justos para llegar a todos, y algunos más para que haya de dónde elegir
func _link() -> void:
	var borders: Dictionary[String, Array] = {}
	for cell in _depth:
		if _depth[cell] > 1.0 or _edge(cell) < 6:
			continue
		var pair: Array[int] = [_map.areas.find(_nearest[cell]), _map.areas.find(_second[cell])]
		pair.sort()
		var key := "%d-%d" % pair
		if not borders.has(key):
			borders[key] = [_map.areas[pair[0]], _map.areas[pair[1]], 0]
		borders[key][2] += 1
	var pairs := borders.values().filter(func(pair: Array) -> bool: return pair[2] >= LONG_ENOUGH)
	_shuffle(pairs)
	for pair: Array in pairs:
		var one: ZoneArea = pair[0]
		var other: ZoneArea = pair[1]
		if not one.steps().has(other) or _random.randf() < MORE_PASSES:
			one.links.append(other)
			other.links.append(one)


func _name_areas(types: Array[AreaType]) -> void:
	for cell in _river:
		if _nearest.has(cell):
			_nearest[cell].is_by_water = true
			_second[cell].is_by_water = true
	# Los que no quedaron unidos a nada no cuentan
	var whole: Array[ZoneArea] = _map.areas.filter(func(area: ZoneArea) -> bool: return area.steps().size() > _map.areas.size() / 2)
	var ends := _pick_ends(whole)
	var start := ends[0]
	var far_end := ends[1]
	var usual: Array[AreaType] = types.filter(func(type: AreaType) -> bool: return type.weight > 0 and not type.is_far_end)
	for type in types:
		if type.can_start and start.type == null:
			start.type = type
		if type.is_far_end:
			far_end.type = type
		if type.is_aside:
			ends[2].type = type
	_shuffle(whole)
	# Primero los que piden algo; después, el resto
	for type in types:
		if type.weight > 0 or type.is_far_end:
			continue
		if type.is_on_the_way:
			var between := _between(whole, start, far_end)
			if not between.is_empty():
				between[0].type = type
				continue
		for needs_water: bool in ([true] if type.by_water else [true, false]):
			var free := whole.filter(func(area: ZoneArea) -> bool:
				return area.type == null and area.is_by_water == needs_water and start not in area.links)
			if not free.is_empty():
				free[0].type = type
				break
	for area in _map.areas:
		if area.type == null:
			var unlike := usual.filter(func(type: AreaType) -> bool: return area.links.all(func(next: ZoneArea) -> bool: return next.type != type))
			area.type = _pick(unlike if not unlike.is_empty() else usual)
	_map.start = start.center


# Los rincones libres por los que se pasa yendo derecho a la salida. Primero los que no están pegados al comienzo
func _between(areas: Array[ZoneArea], start: ZoneArea, far_end: ZoneArea) -> Array[ZoneArea]:
	var from_start := start.walks()
	var from_end := far_end.walks()
	var found := areas.filter(func(area: ZoneArea) -> bool:
		return area.type == null and from_start[area] + from_end[area] < from_start[far_end] + 1)
	found.sort_custom(func(one: ZoneArea, other: ZoneArea) -> bool:
		return from_start[one] + (APART * 10 if one in start.links else 0.0) < from_start[other] + (APART * 10 if other in start.links else 0.0))
	return found


# El comienzo, la salida y el rincón apartado. Entre los que alargan bastante el viaje, los que dan el recorrido más largo;
# si en esta zona no hay, los que más lo alargan
func _pick_ends(areas: Array[ZoneArea]) -> Array[ZoneArea]:
	var best: Array[ZoneArea] = []
	var highest := -INF
	for one in areas:
		var from_one := one.walks()
		for other in areas:
			if one == other:
				continue
			var from_other := other.walks()
			for aside in areas:
				if aside == one or aside == other:
					continue
				var whole := from_one[aside] + from_other[aside]
				var detour := whole / from_one[other]
				var is_good := from_one[other] >= CROSSING and detour >= DETOUR and minf(from_one[aside], from_other[aside]) >= ASIDE
				var score := 1000 + whole if is_good else minf(detour, DETOUR) * minf(1, from_one[other] / CROSSING) ** 2
				if score > highest:
					highest = score
					best = [one, other, aside]
	return best


func _paint() -> void:
	for cell in _depth:
		var wild := _noise.get_noise_2d(cell.x, cell.y)
		var area := _nearest[cell]
		var kind := Terrain.Kind.TALL_GRASS if wild > 0.35 - area.type.tall_grass * 0.7 else Terrain.Kind.GRASS
		if _river.has(cell):
			kind = Terrain.Kind.WATER
		elif _edge(cell) < 3 + wild * 4:
			kind = Terrain.Kind.THICKET
		elif _depth[cell] < WALL + wild * 5 and not _is_by_river(cell):
			kind = Terrain.Kind.THICKET
		_map.set_terrain(cell, kind)


# Donde pasa el río no hace falta selva: ya separa solo
func _is_by_river(cell: Vector2i) -> bool:
	for x in range(-3, 4):
		for y in range(-3, 4):
			if _river.has(cell + Vector2i(x, y)):
				return true
	return false


func _open_passes() -> void:
	for area in _map.areas:
		for other in area.links:
			if _map.areas.find(area) < _map.areas.find(other):
				_along(area.center, other.center, PASS_HALF_WIDTH, func(cell: Vector2i) -> void:
					if _map.terrain_at(cell) == Terrain.Kind.THICKET:
						_map.set_terrain(cell, Terrain.Kind.TALL_GRASS)
					elif _map.terrain_at(cell) == Terrain.Kind.WATER:
						_map.set_terrain(cell, Terrain.Kind.DIRT))
				_along(area.center, other.center, KEPT_FREE, func(cell: Vector2i) -> void: _passes[cell] = true)


# Se pisa más cerca de donde salen, y se van perdiendo
func _tread_trails() -> void:
	for area in _map.areas:
		if area.type.trodden <= 0:
			continue
		for other in area.links:
			_along(area.center, other.center, TRAIL_HALF_WIDTH, func(cell: Vector2i) -> void:
				var fades := area.center.distance_to(Vector2(cell)) / area.type.trodden
				if fades < 1 and _noise.get_noise_2d(cell.x * 3, cell.y * 3 + 1200) + 0.5 > fades * TRAIL_GAPS * 2 \
						and _map.is_walkable(cell):
					_map.set_terrain(cell, Terrain.Kind.DIRT))


# De un punto a otro, sin ir derecho
func _along(from: Vector2, to: Vector2, half_width: float, paint: Callable) -> void:
	var steps := ceili(from.distance_to(to) * 2)
	var side := from.direction_to(to).orthogonal()
	for i in steps + 1:
		var part := float(i) / steps
		var sway := _noise.get_noise_2d(from.x + to.x + i * 0.4, from.y + to.y) * 9 * sin(part * PI)
		_brush(Vector2i((from.lerp(to, part) + side * sway).floor()), half_width, paint)


func _brush(middle: Vector2i, half_width: float, paint: Callable) -> void:
	for x in range(-ceili(half_width), ceili(half_width) + 1):
		for y in range(-ceili(half_width), ceili(half_width) + 1):
			var cell := middle + Vector2i(x, y)
			if Vector2(x, y).length() <= half_width and _map.has_cell(cell):
				paint.call(cell)


func _edge(cell: Vector2i) -> int:
	return mini(mini(cell.x, _map.size - 1 - cell.x), mini(cell.y, _map.size - 1 - cell.y))


func _pick(types: Array) -> AreaType:
	var total := 0.0
	for type: AreaType in types:
		total += type.weight
	var left := _random.randf() * total
	for type: AreaType in types:
		left -= type.weight
		if left <= 0:
			return type
	return types[-1]


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var other := _random.randi_range(0, i)
		var item: Variant = list[i]
		list[i] = list[other]
		list[other] = item


## Si algo le cierra el paso a quien va de un rincón a otro.
func is_in_the_way(thing: ThingPlacement) -> bool:
	return thing.outlines().any(func(outline: PackedVector2Array) -> bool:
		return Array(outline).any(func(point: Vector2) -> bool: return _passes.has(Vector2i(point.floor()))))


func area_at(cell: Vector2i) -> ZoneArea:
	return _nearest[cell]
