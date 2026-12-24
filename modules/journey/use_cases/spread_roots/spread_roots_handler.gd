class_name SpreadRootsHandler
extends RefCounted
## Consulta: dónde asoman las raíces de la planta en un mapa. Es una sola planta: de la raíz madre salen raíces largas que se
## abren hacia toda la zona, por debajo de la tierra y de la selva, y solo asoman de a tramos. No son un camino: pasan por donde
## no se camina. Son más gruesas y asoman más cerca de ella. Cómo crecen depende de quién es la tierra.

const REACH := 55.0        # metros hasta donde se nota la raíz madre
const APART := 13.0        # metros entre las puntas a las que llegan
const STEP := 0.4          # metros entre dos puntos
const WAVE := 1.3          # metros que se tuercen
const LONG := Vector2(2.4, 5.5)   # metros que asoma cada tramo, según la fuerza
const SHORTEST := 1.6      # metros: menos que eso no se muestra
const AT_HEART := 7.0     # metros alrededor de la raíz madre donde ya no se meten: se las ve salir de ella
const SPOKES := 9          # cuántas salen de ella para todos lados
const BESIDE := 0.25       # metros que deja libres junto a algo duro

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


func handle(map: MapData, heart: ThingKind, echoes: Array[ThingKind], soil: RootSoil) -> Array[RootStretch]:
	var stretches: Array[RootStretch] = []
	var hearts := map.things.filter(func(thing: ThingPlacement) -> bool: return thing.kind == heart)
	if hearts.is_empty():
		return stretches
	var center := (hearts[0] as ThingPlacement).position
	# El mismo mapa da siempre las mismas raíces
	var random := RandomNumberGenerator.new()
	random.seed = hash([map.start, center])
	var tips := _tips(map, center, echoes, random)
	var hard := map.things.filter(func(thing: ThingPlacement) -> bool: return not thing.kind.bases.is_empty())
	for i in SPOKES:
		var way := Vector2.from_angle(TAU * (i + random.randf_range(-0.3, 0.3)) / SPOKES)
		_surface(map, hard, _root(center + way * random.randf_range(4.5, AT_HEART), center, random), hearts[0], soil, random, stretches)
	for i in range(1, tips.size()):
		_surface(map, hard, _root(tips[i], _joins(tips, i), random), hearts[0], soil, random, stretches)
	return stretches


# Hasta dónde llegan: a las ruinas y a todos los rincones donde se camina. De la más cercana a la más lejana
func _tips(map: MapData, center: Vector2, echoes: Array[ThingKind], random: RandomNumberGenerator) -> Array[Vector2]:
	var tips: Array[Vector2] = [center]
	for thing in map.things:
		if thing.kind in echoes:
			tips.append(thing.position)
	for attempt in 500:
		var spot := Vector2(random.randf(), random.randf()) * map.size
		if map.is_walkable(Vector2i(spot)) and tips.all(func(tip: Vector2) -> bool: return tip.distance_to(spot) >= APART):
			tips.append(spot)
	tips.sort_custom(func(one: Vector2, other: Vector2) -> bool:
		return one.distance_squared_to(center) < other.distance_squared_to(center))
	return tips


# De cuál sale: una que esté más cerca de la raíz madre, sin dar mucha vuelta
func _joins(tips: Array[Vector2], index: int) -> Vector2:
	var best := tips[0]
	var shortest := INF
	for i in index:
		var long := tips[index].distance_to(tips[i]) * 1.6 + tips[i].distance_to(tips[0])
		if long < shortest:
			shortest = long
			best = tips[i]
	return best


func _root(from: Vector2, to: Vector2, random: RandomNumberGenerator) -> PackedVector2Array:
	var points := PackedVector2Array()
	var count := ceili(from.distance_to(to) / STEP)
	var side := from.direction_to(to).orthogonal()
	var phase := random.randf_range(0, TAU)
	for i in count + 1:
		var part := float(i) / count
		points.append(from.lerp(to, part) + side * sin(phase + i * STEP * 0.75) * WAVE * sin(part * PI))
	return points


# Asoma, se mete, y vuelve a asomar. Se mete antes del agua, de la selva cerrada y de lo duro
func _surface(
		map: MapData, hard: Array, root: PackedVector2Array, heart: ThingPlacement, soil: RootSoil,
		random: RandomNumberGenerator, stretches: Array[RootStretch],
) -> void:
	var center := heart.position
	var at := 0
	while at < root.size():
		var strength := clampf(1 - root[at].distance_to(center) / REACH, 0, 1)
		var long := lerpf(LONG.x, LONG.y, strength) * soil.growth * random.randf_range(0.75, 1.25)
		var points := PackedVector2Array()
		while at < root.size() and (points.size() * STEP < long or root[at].distance_to(center) < AT_HEART) and _is_free(map, hard, heart, root[at]):
			points.append(root[at])
			at += 1
		if points.size() * STEP >= SHORTEST:
			stretches.append(RootStretch.new(points, strength, points[-1].distance_to(center) < STEP * 2))
			at += roundi(lerpf(soil.far_gap, soil.near_gap, strength) * random.randf_range(0.7, 1.3) / STEP)
		else:
			at += 1


func _is_free(map: MapData, hard: Array, heart: ThingPlacement, place: Vector2) -> bool:
	var ground := map.terrain_at(Vector2i(place.floor()))
	return Terrain.is_walkable(ground) and hard.all(func(thing: ThingPlacement) -> bool:
		return thing == heart or thing.position.distance_to(place) > thing.reach() * 0.7 + BESIDE)
