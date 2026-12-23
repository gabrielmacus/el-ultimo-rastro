class_name SpreadRootsHandler
extends RefCounted
## Consulta: dónde asoman las raíces de la planta en un mapa. No son un camino: son señales, más fuertes y más juntas cerca
## de la raíz madre. Alrededor de las ruinas también hay más. Cómo crecen depende de quién es la tierra.

const REACH := 40.0        # metros hasta donde se nota la raíz madre
const ECHO_REACH := 10.0   # y una ruina
const ECHO := 0.85         # cuánto pesa una ruina al lado de la raíz madre
const DRIFT := 0.35        # radianes: cuánto se puede desviar cada una

var _get_host: GetHostHandler


func _init(get_host: GetHostHandler) -> void:
	_get_host = get_host


## De la tribu dueña de la zona. Si no hay ninguna, la primera ficha.
func soil_of(soils: Array[RootSoil]) -> RootSoil:
	var host := _get_host.handle(null)
	for soil in soils:
		if host != null and soil.bond == host.bond:
			return soil
	return soils[0]


func handle(map: MapData, heart: ThingKind, echoes: Array[ThingKind], soil: RootSoil) -> Array[RootPatch]:
	var patches: Array[RootPatch] = []
	var hearts := map.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind == heart)
	if hearts.is_empty():
		return patches
	var center := (hearts[0] as ThingPlacement).position
	var ruins := map.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind in echoes)
	# El mismo mapa da siempre las mismas raíces
	var random := RandomNumberGenerator.new()
	random.seed = hash([map.start, center])
	for cell in _shuffled(map, random):
		var position := Vector2(cell) + Vector2(random.randf(), random.randf())
		var strength := _strength(position, center, ruins)
		if _has_room(patches, position, lerpf(soil.far_gap, soil.near_gap, strength)):
			var toward := position.direction_to(center).rotated(random.randf_range(-DRIFT, DRIFT))
			patches.append(RootPatch.new(position, toward, strength))
	return patches


func _shuffled(map: MapData, random: RandomNumberGenerator) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in map.size:
		for y in map.size:
			if map.is_walkable(Vector2i(x, y)):
				cells.append(Vector2i(x, y))
	for i in range(cells.size() - 1, 0, -1):
		var other := random.randi_range(0, i)
		var cell := cells[i]
		cells[i] = cells[other]
		cells[other] = cell
	return cells


func _strength(position: Vector2, center: Vector2, ruins: Array[ThingPlacement]) -> float:
	var strength := maxf(0, 1 - position.distance_to(center) / REACH)
	for ruin in ruins:
		strength = maxf(strength, ECHO * (1 - position.distance_to(ruin.position) / ECHO_REACH))
	return strength


func _has_room(patches: Array[RootPatch], position: Vector2, gap: float) -> bool:
	for patch in patches:
		if patch.position.distance_to(position) < gap:
			return false
	return true
