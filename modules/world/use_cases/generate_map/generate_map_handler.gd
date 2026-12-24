class_name GenerateMapHandler
extends RefCounted
## Arma un mapa a partir de una semilla (la misma semilla da siempre el mismo mapa): selva con bordes cerrados,
## un río que la cruza y un camino que pasa el río por un puente. Todo lo caminable queda conectado.

const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const RIVER_HALF_WIDTH := 1.8
const PATH_HALF_WIDTH := 1.2
const PATH_MARGIN := 7
const START_CLEARANCE := 2.0
const ATTEMPTS := 2000
const FIRST_HERALD := 6.0   # metros del lugar al primer resto
const FARTHER := 1.3        # y cuánto más separado está cada uno del anterior
const FARTHEST := 13.0     # pero nunca más que esto: desde uno, casi se ve el siguiente
const TOGETHER := 3.0       # metros entre dos caminos que todavía son el mismo
const WITHIN_REACH := 1.0   # metros
const FROM_EDGE := 0.8      # y desde el borde de algo que no se atraviesa
const IN_FRONT := Vector2(0.45, 0.45)   # cuánto se corre el claro de un lugar hacia adelante, según su tamaño


## Con `types`, la zona tiene rincones; sin ellos, es un solo lugar abierto.
func handle(map_seed: int, size: int, kinds: Array[ThingKind], types: Array[AreaType] = [], places := 99) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = map_seed
	var noise := FastNoiseLite.new()
	noise.seed = random.randi()
	noise.frequency = 0.08

	var map := MapData.new(size)
	var shape: ShapeZone
	if types.is_empty():
		_paint(map, noise, random)
	else:
		shape = ShapeZone.new()
		shape.handle(map, types, noise, random)
	_close_unreachable(map)
	if shape != null:
		_settle(map, kinds, places, random)
		_herald(map, shape, random)
		_lay_by_the_way(map, shape, kinds, random)
	_scatter(map, kinds, shape, random)
	_open_pockets(map)
	EventBus.publish(MapGeneratedEvent.new(map))


func _paint(map: MapData, noise: FastNoiseLite, random: RandomNumberGenerator) -> void:
	# El río va de lado a lado y el camino lo cruza. La mitad de las veces, con los ejes cambiados
	var turned := random.randf() < 0.5
	var river_middle := map.size * random.randf_range(0.4, 0.65)
	var path_middle := map.size * random.randf_range(0.35, 0.65)
	for along in map.size:
		for across in map.size:
			var cell := Vector2i(across, along) if turned else Vector2i(along, across)
			var river := absf(along - river_middle - noise.get_noise_2d(across * 0.5, 500) * 14)
			var path := absf(across - path_middle - noise.get_noise_2d(along * 0.3, 900) * 10)
			var edge := mini(mini(cell.x, map.size - 1 - cell.x), mini(cell.y, map.size - 1 - cell.y))
			var wild := noise.get_noise_2d(cell.x, cell.y)

			var kind := Terrain.Kind.TALL_GRASS if wild > 0.08 else Terrain.Kind.GRASS
			if river < RIVER_HALF_WIDTH:
				kind = Terrain.Kind.WATER
			if path < PATH_HALF_WIDTH and along >= PATH_MARGIN and along < map.size - PATH_MARGIN:
				kind = Terrain.Kind.DIRT
				if along == PATH_MARGIN and path < 0.5:
					map.start = Vector2(cell) + Vector2(0.5, 0.5)
			elif edge < 3 + wild * 4:
				kind = Terrain.Kind.THICKET
			map.set_terrain(cell, kind)


# Los claros a los que no se puede llegar se vuelven matorral
func _close_unreachable(map: MapData) -> void:
	var reached: Dictionary[Vector2i, bool] = {Vector2i(map.start): true}
	var pending: Array[Vector2i] = [Vector2i(map.start)]
	while not pending.is_empty():
		var cell: Vector2i = pending.pop_back()
		for side in SIDES:
			var next := cell + side
			if map.is_walkable(next) and not reached.has(next):
				reached[next] = true
				pending.append(next)
	for x in map.size:
		for y in map.size:
			var cell := Vector2i(x, y)
			if map.is_walkable(cell) and not reached.has(cell):
				map.set_terrain(cell, Terrain.Kind.THICKET)


# Cada lugar único va en un rincón que lo pueda tener, uno por rincón. No todos están en todas las zonas
func _settle(map: MapData, kinds: Array[ThingKind], places: int, random: RandomNumberGenerator) -> void:
	var asked := kinds.filter(func(kind: ThingKind) -> bool: return kind.amount > 0 and not kind.is_by_the_way)
	var fixed := asked.filter(func(kind: ThingKind) -> bool:
		return map.areas.any(func(area: ZoneArea) -> bool: return area.type.weight == 0 and kind in area.type.hosts))
	var others: Array[ThingKind] = []
	for kind: ThingKind in asked:
		if kind not in fixed:
			for i in kind.amount - int(kind.is_always_there and _settle_aside(map, kind, random)):
				others.append(kind)
	for i in range(others.size() - 1, 0, -1):
		var other := random.randi_range(0, i)
		var kind := others[i]
		others[i] = others[other]
		others[other] = kind
	for kind: ThingKind in fixed + others.slice(0, places):
		var free := map.areas.filter(func(area: ZoneArea) -> bool:
			return not area.is_taken and kind in area.type.hosts \
				and (kind in fixed or area.center.distance_to(map.start) >= kind.far_from_start))
		while not free.is_empty():
			var area: ZoneArea = free.pop_at(random.randi_range(0, free.size() - 1))
			if _put_near(map, kind, area.center, 0.7, random) or (kind in fixed and _put_near(map, kind, area.center, 0.4, random)):
				area.is_taken = true
				break


# Lo que hace falta para seguir va en el rincón que queda más a trasmano: hay que ir a buscarlo. Si ahí no entra, en el que sigue
func _settle_aside(map: MapData, kind: ThingKind, random: RandomNumberGenerator) -> bool:
	var detours := _detours(map)
	var free := detours.keys().filter(func(area: ZoneArea) -> bool: return not area.is_taken and area.type.weight > 0)
	free.sort_custom(func(one: ZoneArea, other: ZoneArea) -> bool: return detours[one] > detours[other])
	for area: ZoneArea in free:
		for open: float in [0.7, 0.4]:
			if _put_near(map, kind, area.center, open, random):
				area.is_taken = true
				return true
	return false


# Restos al costado del camino que lleva hasta un lugar: cada vez más seguido, y del comienzo para allá. Siempre hay donde ese
# camino se aparta del que va a la salida: si no, quien va derecho no se entera
func _herald(map: MapData, shape: ShapeZone, random: RandomNumberGenerator) -> void:
	var grid := WalkGrid.new()
	grid.open(map)
	for thing: ThingPlacement in map.things.filter(func(placed: ThingPlacement) -> bool: return placed.kind.heralds != null):
		var there := grid.way(map.start, thing.position)
		for far_end: ZoneArea in map.areas.filter(func(one: ZoneArea) -> bool: return one.type.is_far_end):
			var fork := _fork(there, grid.way(map.start, far_end.center))
			_drop_beside(map, shape, thing.kind.heralds, there[fork], random)
			_drop_beside(map, shape, thing.kind.heralds, there[mini(fork + roundi(FIRST_HERALD / WalkGrid.STEP), there.size() - 1)], random)
		there.reverse()
		var left := FIRST_HERALD
		var gap := FIRST_HERALD
		for i in range(1, there.size()):
			left -= there[i - 1].distance_to(there[i])
			if left <= 0:
				_drop_beside(map, shape, thing.kind.heralds, there[i], random)
				gap = minf(gap * FARTHER, FARTHEST)
				left += gap


# Repartidas a lo largo de los dos caminos, una en cada uno por vez
func _lay_by_the_way(map: MapData, shape: ShapeZone, kinds: Array[ThingKind], random: RandomNumberGenerator) -> void:
	var grid := WalkGrid.new()
	grid.open(map)
	var ways: Array[PackedVector2Array] = []
	for thing in map.things:
		if thing.kind.is_always_there:
			ways.append(grid.way(map.start, thing.position))
	for area in map.areas:
		if area.type.is_far_end:
			ways.append(grid.way(map.start, area.center))
	ways = ways.filter(func(way: PackedVector2Array) -> bool: return not way.is_empty())
	for kind in kinds:
		if not kind.is_by_the_way or ways.is_empty():
			continue
		for i in kind.amount:
			var way := ways[i % ways.size()]
			var middle := roundi((way.size() - 1) * (i + 1.0) / (kind.amount + 1.0))
			for away in way.size() * 2:   # si ahí no entra, un poco antes o un poco después
				var at := middle + ceili(away / 2.0) * (1 if away % 2 == 0 else -1)
				if at >= 0 and at < way.size() and _drop_beside(map, shape, kind, way[at], random):
					break


# El último punto de un camino que todavía va junto al otro
func _fork(way: PackedVector2Array, other: PackedVector2Array) -> int:
	var last := 0
	for i in way.size():
		if Array(other).any(func(point: Vector2) -> bool: return point.distance_to(way[i]) < TOGETHER):
			last = i
	return last


func _drop_beside(map: MapData, shape: ShapeZone, kind: ThingKind, place: Vector2, random: RandomNumberGenerator) -> bool:
	for attempt in 30:
		var position := place + Vector2.from_angle(random.randf() * TAU) * random.randf_range(1.0, 4.5)
		var thing := ThingPlacement.new(kind, position)
		if map.is_walkable(Vector2i(position.floor())) and _has_room(map, position, kind.spacing) and not shape.is_in_the_way(thing):
			map.things.append(thing)
			return true
	return false


# Cuántos metros camina quien va del comienzo a la salida pasando por cada rincón
func _detours(map: MapData) -> Dictionary[ZoneArea, float]:
	var from_start: Dictionary[ZoneArea, float] = {}
	var from_end: Dictionary[ZoneArea, float] = {}
	for area in map.areas:
		if area.center == map.start:
			from_start = area.walks()
		if area.type.is_far_end:
			from_end = area.walks()
	var detours: Dictionary[ZoneArea, float] = {}
	for area in from_start:
		if from_end.has(area):
			detours[area] = from_start[area] + from_end[area]
	return detours


func _put_near(map: MapData, kind: ThingKind, center: Vector2, open: float, random: RandomNumberGenerator) -> bool:
	for attempt in 200:
		var position := Vector2((center + Vector2.from_angle(random.randf() * TAU) * (2 + attempt * 0.025)).floor()) + Vector2(0.5, 0.5)
		if map.is_walkable(Vector2i(position)) and _is_open(map, position, kind.clearing * open) and _has_room(map, position, kind.spacing) \
				and (kind.raised == null or _has_ground(map, position, kind.raised)):
			map.things.append(ThingPlacement.new(kind, position))
			return true
	return false


func _is_open(map: MapData, position: Vector2, reach: float) -> bool:
	for i in 12:
		if not map.is_walkable(Vector2i((position + Vector2.from_angle(TAU * i / 12) * reach).floor())):
			return false
	return true


func _scatter(map: MapData, kinds: Array[ThingKind], shape: ShapeZone, random: RandomNumberGenerator) -> void:
	for kind in kinds:
		if shape == null:
			for i in kind.amount:
				_hide(map, kind, random)
		for x in map.size:
			for y in map.size:
				var cell := Vector2i(x, y)
				var chance: float = kind.chances.get(map.terrain_at(cell), 0.0)
				if shape != null and map.is_walkable(cell):
					chance *= shape.area_at(cell).type.plenty.get(kind, 1.0)
				if random.randf() >= chance or (kind.only_on_shore and not _is_shore(map, cell)):
					continue
				var position := Vector2(cell) + Vector2(0.5, 0.5)
				if not kind.only_on_shore:
					position += Vector2(random.randf_range(-0.4, 0.4), random.randf_range(-0.4, 0.4))
				var thing := ThingPlacement.new(kind, position)
				if _has_room(map, position, kind.spacing) and (shape == null or not shape.is_in_the_way(thing)):
					map.things.append(thing)


# Lo que quedó encerrado entre árboles y rocas se abre: se saca lo que le cierra el paso
func _open_pockets(map: MapData) -> void:
	var grid := WalkGrid.new()
	grid.open(map)
	var ids: Dictionary[ThingPlacement, Array] = {}
	for thing in map.things:
		if not thing.kind.bases.is_empty():
			ids[thing] = thing.outlines().map(grid.add)
	while true:
		var reached := grid.reached_from(map.start)
		var closing := ids.keys().filter(func(thing: ThingPlacement) -> bool: return thing.kind.amount == 0 and _closes(thing, grid, reached))
		if closing.is_empty():
			map.things = map.things.filter(func(thing: ThingPlacement) -> bool:
				return thing.kind.amount > 0 or _is_near(thing.position, reached, maxf(WITHIN_REACH, thing.reach() + FROM_EDGE)) \
					or (not thing.kind.bases.is_empty() and map.terrain_at(Vector2i(thing.position.floor())) == Terrain.Kind.THICKET))
			return
		for thing: ThingPlacement in closing:
			ids[thing].map(grid.remove)
			ids.erase(thing)
			map.things.erase(thing)


# Lo que quedó en un rincón donde no se entra, no está. Los árboles de la selva cerrada sí: son el fondo
func _is_near(place: Vector2, reached: Dictionary[Vector2i, bool], within: float) -> bool:
	var points := ceili(within / WalkGrid.STEP)
	for x in range(-points, points + 1):
		for y in range(-points, points + 1):
			var point := Vector2i((place / WalkGrid.STEP).round()) + Vector2i(x, y)
			if reached.has(point) and (Vector2(point) * WalkGrid.STEP).distance_to(place) <= within:
				return true
	return false


# Si de un lado se llega y del otro no
func _closes(thing: ThingPlacement, grid: WalkGrid, reached: Dictionary[Vector2i, bool]) -> bool:
	var around := thing.reach() + WalkGrid.BODY + WalkGrid.STEP
	var is_reached := false
	var closed := 0
	var from := Vector2i(((thing.position - Vector2.ONE * around) / WalkGrid.STEP).ceil())
	var to := Vector2i(((thing.position + Vector2.ONE * around) / WalkGrid.STEP).floor())
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			var point := Vector2i(x, y)
			is_reached = is_reached or reached.has(point)
			closed += int(grid.is_free(point) and not reached.has(point))
	return is_reached and closed > 0


func _hide(map: MapData, kind: ThingKind, random: RandomNumberGenerator) -> void:
	for attempt in ATTEMPTS:
		var cell := Vector2i(random.randi_range(0, map.size - 1), random.randi_range(0, map.size - 1))
		var position := Vector2(cell) + Vector2(0.5, 0.5)
		if map.is_walkable(cell) and map.terrain_at(cell) != Terrain.Kind.DIRT \
				and position.distance_to(map.start) >= kind.far_from_start and _has_room(map, position, kind.spacing) \
				and (kind.raised == null or _has_ground(map, position, kind.raised)):
			map.things.append(ThingPlacement.new(kind, position))
			return


# Lo que se pisa va entero en tierra firme, con lugar para llegar a sus accesos
func _has_ground(map: MapData, position: Vector2, raised: RaisedGround) -> bool:
	var points := Array(raised.outline)
	for access in raised.accesses:
		points.append(access.foot + access.top.direction_to(access.foot))
	for point: Vector2 in points:
		for i in 4:
			if not map.is_walkable(Vector2i((position + point * (i + 1) / 4.0).floor())):
				return false
	return true


func _is_shore(map: MapData, cell: Vector2i) -> bool:
	return SIDES.any(func(side: Vector2i) -> bool: return map.is_walkable(cell + side))


func _has_room(map: MapData, position: Vector2, spacing: float) -> bool:
	if position.distance_to(map.start) < START_CLEARANCE:
		return false
	for thing in map.things:
		if thing.position.distance_to(position) < maxf(spacing, thing.kind.clearing):
			return false
		# Que un árbol alto no tape la entrada
		if (thing.position + IN_FRONT * thing.kind.clearing).distance_to(position) < thing.kind.clearing:
			return false
	return true
