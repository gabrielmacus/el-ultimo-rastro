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
const IN_FRONT := Vector2(0.45, 0.45)   # cuánto se corre el claro de un lugar hacia adelante, según su tamaño


func handle(map_seed: int, size: int, kinds: Array[ThingKind]) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = map_seed
	var noise := FastNoiseLite.new()
	noise.seed = random.randi()
	noise.frequency = 0.08

	var map := MapData.new(size)
	_paint(map, noise, random)
	_close_unreachable(map)
	_scatter(map, kinds, random)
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


func _scatter(map: MapData, kinds: Array[ThingKind], random: RandomNumberGenerator) -> void:
	for kind in kinds:
		for i in kind.amount:
			_hide(map, kind, random)
		for x in map.size:
			for y in map.size:
				var cell := Vector2i(x, y)
				var chance: float = kind.chances.get(map.terrain_at(cell), 0.0)
				if random.randf() >= chance or (kind.only_on_shore and not _is_shore(map, cell)):
					continue
				var position := Vector2(cell) + Vector2(0.5, 0.5)
				if not kind.only_on_shore:
					position += Vector2(random.randf_range(-0.4, 0.4), random.randf_range(-0.4, 0.4))
				if _has_room(map, position, kind.spacing):
					map.things.append(ThingPlacement.new(kind, position))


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
			return
		for thing: ThingPlacement in closing:
			ids[thing].map(grid.remove)
			ids.erase(thing)
			map.things.erase(thing)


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
				and position.distance_to(map.start) >= kind.far_from_start and _has_room(map, position, kind.spacing):
			map.things.append(ThingPlacement.new(kind, position))
			return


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
