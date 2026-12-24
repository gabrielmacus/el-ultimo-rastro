class_name RuinData
extends RefCounted
## Una ruina por dentro. Es otro lugar donde se camina, lejos del mapa: afuera todo sigue como estaba.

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
var spare_floors := PackedVector2Array()   # las losas que recién se aflojan cuando despierta
var crack: Array[Vector2i] = []   # las celdas de la pared rajada. Vacío = ya se rompió
var collapse: CollapseData   # si se está viniendo abajo
var awake := 0
var rolls_in := 0.0         # segundos hasta la próxima piedra
var rock: HazardData        # la última que soltó
var inside: Array[int] = []   # los exploradores que están adentro
var carried: Array[TreasureData] = []   # lo que sacaron en esta entrada: es de ellos recién afuera
var is_shut := false        # la entrada se vino abajo


func bounds() -> Rect2:
	return Rect2(origin, Vector2.ONE * map.size)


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
