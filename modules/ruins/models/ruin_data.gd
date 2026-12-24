class_name RuinData
extends RefCounted
## Una ruina por dentro. Es otro lugar donde se camina, lejos del mapa: afuera todo sigue como estaba.

const FROM_WALL := 0.5   # metros
const FROM_FRONT := 0.3  # metros
const CLEAR := 1.7       # metros libres alrededor de cada paso
const GUARDED := 2       # cuál de las cosas de la entrada es la estatua que cuida
const FIRES := 3         # al fondo

var type: RuinType
var map: MapData            # sus celdas, contadas desde su esquina
var origin: Vector2         # metros: dónde está esa esquina
var door: Vector2           # metros: la entrada, en el mapa de afuera
var way_out: Vector2        # y por dónde se sale, adentro
var arrival: Vector2        # dónde aparece quien entra
var landing: Vector2        # y dónde cae quien viene de arriba
var rooms: Array[Rect2] = []   # metros. La primera es la de la puerta
var halls: Array[HallData] = []
var treasures: Array[TreasureData] = []
var chamber: ChamberData    # la sala de las paredes que se cierran, o null
var dwellers: Array[DwellerData] = []   # los que viven adentro
var loose_floors := PackedVector2Array()   # las losas flojas de siempre
var spare_floors := PackedVector2Array()   # las losas que recién se aflojan cuando despierta
var crack: Array[Vector2i] = []   # las celdas de la pared rajada. Vacío = ya se rompió
var collapse: CollapseData   # si se está viniendo abajo
var awake := 0
var rolls_in := 0.0         # segundos hasta la próxima piedra
var rock: HazardData        # la última que soltó
var inside: Array[int] = []   # los exploradores que están adentro
var leaving: Array[int] = []   # los que se están yendo a otra zona por el túnel
var carried: Array[TreasureData] = []   # lo que sacaron en esta entrada: es de ellos recién afuera
var is_known := false       # si un explorador ya sabe dónde está
var is_shut := false        # la entrada se vino abajo


func bounds() -> Rect2:
	return Rect2(origin, Vector2.ONE * map.size)


## Dónde está el túnel del fondo: en el rincón de esa sala más apartado de lo que hay y de los pasos.
func passage() -> Vector2:
	var room := rooms[RuinPlan.Room.DEEPEST]
	var taken := PackedVector2Array(treasures.map(func(treasure: TreasureData) -> Vector2: return treasure.position))
	taken.append_array(spread(wall_spots(RuinPlan.Room.DEEPEST, true), FIRES))
	for hall in halls:
		taken.append(hall.ends[0])
		taken.append(hall.ends[-1])
	for dweller in dwellers:
		taken.append_array(dweller.places)
	var best := room.get_center()
	var free := 0.0
	for x in range(2, roundi(room.size.x) - 1):
		for y in range(2, roundi(room.size.y) - 1):
			var place := room.position + Vector2(x, y)
			var nearest := INF
			for other in taken:
				nearest = minf(nearest, place.distance_to(other))
			if nearest > free:
				free = nearest
				best = place
	return best


## Lo que hay contra la pared de la entrada: fuego, estatua, estatua, fuego.
func statues() -> PackedVector2Array:
	return spread(wall_spots(RuinPlan.Room.DOOR, true), 4)


## Dónde quedó el que no salió: contra una pared de adelante de la entrada, sin asomar por encima.
func remains() -> Vector2:
	var spots := wall_spots(RuinPlan.Room.DOOR, false)
	return from_front(RuinPlan.Room.DOOR, spots[spots.size() - 1])


## Más adentro que lo demás, si es una pared de adelante: contra ella, asomaría por encima.
func from_front(room: RuinPlan.Room, spot: Vector2) -> Vector2:
	return spot.min(rooms[room].end - Vector2.ONE * (FROM_WALL + FROM_FRONT))


## Los lugares pegados a las paredes de una sala, lejos de los pasos. `behind`: solo las que quedan al fondo de la pantalla.
func wall_spots(which: RuinPlan.Room, behind: bool) -> PackedVector2Array:
	var room := rooms[which]
	var spots := PackedVector2Array()
	for y in range(roundi(room.size.y) - 1, -1, -1):
		spots.append(room.position + Vector2(FROM_WALL, y + 0.5))
	for x in range(1, roundi(room.size.x)):
		spots.append(room.position + Vector2(x + 0.5, FROM_WALL))
	if not behind:
		for y in range(1, roundi(room.size.y)):
			spots.append(Vector2(room.end.x - FROM_WALL, room.position.y + y + 0.5))
		for x in range(1, roundi(room.size.x) - 1):
			spots.append(Vector2(room.position.x + x + 0.5, room.end.y - FROM_WALL))
	var doors: PackedVector2Array = [way_out]
	for hall in halls:
		doors.append(hall.ends[0])
		doors.append(hall.ends[-1])
	var free := PackedVector2Array()
	for spot in spots:
		if Array(doors).all(func(door_at: Vector2) -> bool: return door_at.distance_to(spot) > CLEAR):
			free.append(spot)
	return free


## Si un lugar de `wall_spots` está contra la pared que corre a lo largo de x.
static func is_on_top_wall(room: Rect2, place: Vector2) -> bool:
	return place.y - room.position.y < 1 and place.x - room.position.x > 1


## Dónde toca el piso la pared que tiene atrás.
static func foot_of_wall(room: Rect2, place: Vector2) -> Vector2:
	return Vector2(place.x, room.position.y) if is_on_top_wall(room, place) else Vector2(room.position.x, place.y)


## Repartidos a lo largo de la pared.
static func spread(spots: PackedVector2Array, count: int) -> PackedVector2Array:
	var chosen := PackedVector2Array()
	for i in mini(count, spots.size()):
		chosen.append(spots[roundi((i + 0.5) * spots.size() / mini(count, spots.size()) - 0.5)])
	return chosen


func is_floor(place: Vector2) -> bool:
	return map.is_walkable(cell_at(place))


func cell_at(place: Vector2) -> Vector2i:
	return Vector2i((place - origin).floor())


## Dónde hay piso hueco en el mapa de afuera, y adónde se cae: encima de cualquier sala que no sea la de la puerta. Primero lo que
## está más cerca de donde se cae.
func hollows() -> Dictionary[Vector2, Vector2]:
	var places: Array[Vector2] = []
	for room: Rect2 in rooms.slice(1):
		for x in range(1, ceili(room.size.x), 2):
			for y in range(1, ceili(room.size.y), 2):
				places.append(room.position + Vector2(x, y))
	places.sort_custom(func(one: Vector2, other: Vector2) -> bool: return one.distance_to(landing) < other.distance_to(landing))
	var found: Dictionary[Vector2, Vector2] = {}
	for place in places:
		found[door + place - way_out] = landing
	return found


## Los pasillos por los que se vuelve a la puerta por el camino más corto desde un lugar.
func way_back(place: Vector2) -> Array[HallData]:
	var start := 0
	for i in rooms.size():
		if rooms[i].grow(1).has_point(place):
			start = i
	var far: Dictionary[int, float] = {start: 0.0}
	var came: Dictionary[int, HallData] = {}
	var pending: Array[int] = [start]
	while not pending.is_empty():
		var room: int = pending.pop_front()
		for hall in halls:
			if hall.is_closed or room not in [hall.from, hall.to]:
				continue
			var next := hall.to if room == hall.from else hall.from
			var walked := far[room] + hall.length()
			if walked < far.get(next, INF):
				far[next] = walked
				came[next] = hall
				pending.append(next)
	var way: Array[HallData] = []
	var here := 0
	while came.has(here) and here != start:
		way.push_front(came[here])
		here = came[here].from if came[here].to == here else came[here].to
	return way
