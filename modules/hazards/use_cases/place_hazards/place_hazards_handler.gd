class_name PlaceHazardsHandler
extends RefCounted
## Reparte los peligros quietos de una zona. No hay una cantidad: cada uno necesita un motivo para estar ahí y que el ritmo lo pida.

const NEAR_HOME := 1       # rincones hasta la aldea: lo que está más cerca que esto, la tribu lo cuida
const ROOM := 1.5          # metros libres alrededor: siempre se puede pasar al costado
const FROM_START := 14.0   # metros
const TRIES := 14          # lugares que se prueban en cada paso
const EVERY := 4           # de los puntos del camino, uno cada tantos: alcanza y es mucho más rápido
const WIDEST := 0.65       # metros: el pozo más grande, tapado
const SPREAD := 2.5        # metros a los costados del medio del paso

var _hazards: HazardRepository
var _get_position: GetPositionHandler
var _trace_way: TraceWayHandler
var _random: RandomNumberGenerator


func _init(
		hazards: HazardRepository, get_position: GetPositionHandler, trace_way: TraceWayHandler, random: RandomNumberGenerator,
) -> void:
	_hazards = hazards
	_get_position = get_position
	_trace_way = trace_way
	_random = random


## `side` es el bando de quien vive en la zona. Devuelve el ritmo que quedó.
func handle(types: Array[HazardType], pace: RhythmType, side: StringName) -> Rhythm:
	var rhythm := Rhythm.new(pace, routes(), _beats())
	for type in types:
		if type.motive == Motive.Kind.BENEATH:
			_lay_above_hollows(rhythm, type)
		elif type.motive == Motive.Kind.TRAIL:
			_lay_along_trails(rhythm, type, side)
	return rhythm


## Por dónde puede ir alguien: del comienzo a cada lugar, y de cada lugar a la salida.
func routes() -> Array[PackedVector2Array]:
	var map := _hazards.map
	var found: Array[PackedVector2Array] = []
	var exits := map.areas.filter(func(area: ZoneArea) -> bool: return area.type.is_far_end)
	for thing in map.things:
		if thing.kind.amount == 0:
			continue
		found.append(_trace(map.start, thing.position))
		for exit: ZoneArea in exits:
			if exit.center.distance_to(thing.position) > ROOM * 4:
				found.append(_trace(thing.position, exit.center))
	return found


func _trace(from: Vector2, to: Vector2) -> PackedVector2Array:
	var way := _trace_way.handle(from, to)
	var route := PackedVector2Array()
	for i in way.size():
		if i % EVERY == 0 or i == way.size() - 1:
			route.append(way[i])
	return route


func _beats() -> Array[BeatData]:
	var beats: Array[BeatData] = []
	for thing in _hazards.map.things:
		if thing.kind.amount > 0:
			beats.append(BeatData.new(thing.kind.id, thing.position, false))
	for id in _hazards.others:
		beats.append(BeatData.new(_hazards.others[id], _get_position.handle(id), id in _hazards.fierce))
	return beats


# Es otra entrada, no un relleno: alcanza con que no moleste. Una sola por cada lugar al que se cae
func _lay_above_hollows(rhythm: Rhythm, type: HazardType) -> void:
	var led: Array[Vector2] = []
	for place in _hazards.hollows:
		var down := _hazards.hollows[place]
		if down not in led and _has_room(place) and rhythm.allows(type.display_name, place):
			led.append(down)
			_lay(rhythm, type, place, down, &"")


# Se agrega de a uno, siempre donde más falta, hasta que no hace falta más
func _lay_along_trails(rhythm: Rhythm, type: HazardType, side: StringName) -> void:
	var places := _trail_places()
	while true:
		var best := Vector2.INF
		var most := 0.0
		for place in places:
			var wanted := rhythm.wants(place)
			if wanted > most and rhythm.allows(type.display_name, place):
				most = wanted
				best = place
		if best == Vector2.INF:
			return
		_lay(rhythm, type, best, HazardData.NOWHERE, side)


func _lay(rhythm: Rhythm, type: HazardType, place: Vector2, leads_to: Vector2, side: StringName) -> void:
	rhythm.add(BeatData.new(type.display_name, place, true))
	var hazard := _hazards.add(type, place)
	hazard.leads_to = leads_to
	hazard.side = side
	EventBus.publish(HazardLaidEvent.new(hazard))


# En los pasos que cuida la aldea y en los que usan los animales
func _trail_places() -> Array[Vector2]:
	var map := _hazards.map
	var dens: Array[ZoneArea] = []
	for id in _hazards.others:
		dens.append(_area_at(_get_position.handle(id)))
	var places: Array[Vector2] = []
	for area in map.areas:
		for other in area.links:
			if map.areas.find(area) > map.areas.find(other) or \
					not (area in dens or other in dens or _steps_home(area) <= NEAR_HOME or _steps_home(other) <= NEAR_HOME):
				continue
			for i in TRIES:
				var way := area.center.lerp(other.center, _random.randf_range(0.15, 0.85))
				var place := way + Vector2.from_angle(_random.randf() * TAU) * _random.randf() * SPREAD
				if _has_room(place):
					places.append(place)
	return places


func _area_at(place: Vector2) -> ZoneArea:
	var nearest: ZoneArea = null
	for area in _hazards.map.areas:
		if nearest == null or area.center.distance_to(place) < nearest.center.distance_to(place):
			nearest = area
	return nearest


func _steps_home(area: ZoneArea) -> int:
	var steps := area.steps()
	var nearest := 99
	for other in steps:
		if other.type.trodden > 0:
			nearest = mini(nearest, steps[other])
	return nearest


func _has_room(place: Vector2) -> bool:
	var map := _hazards.map
	if place.distance_to(map.start) < FROM_START:
		return false
	for i in 12:
		if not map.is_walkable(Vector2i((place + Vector2.from_angle(TAU * i / 12) * ROOM).floor())):
			return false
	return map.things.all(func(thing: ThingPlacement) -> bool:
		return thing.position.distance_to(place) > thing.reach() + ROOM and not thing.hides(place, HazardData.HOLE * WIDEST))
