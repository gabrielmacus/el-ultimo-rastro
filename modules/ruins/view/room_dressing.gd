class_name RoomDressing
extends Node2D
## Lo que hace distinta a cada sala: la entrada con sus estatuas y las huellas de otro, la de las raíces, la inundada y la del
## altar. Es solo dibujo, y lo que es de piedra no se atraviesa.

const BODY := 0.32          # metros
const TINTS: Dictionary[RuinPlan.Room, Color] = {
	RuinPlan.Room.DOOR: Color(0.95, 1.0, 0.95),
	RuinPlan.Room.HALFWAY: Color(0.86, 0.95, 1.1),
	RuinPlan.Room.DEEPEST: Color(1.08, 0.95, 0.82),
	RuinPlan.Room.LOOSE: Color(0.8, 0.95, 0.68),
	RuinPlan.Room.CLOSING: Color(1.05, 0.92, 0.85),
}
const STATUE_SINK := 9.0    # píxeles
const RELIEF_UP := 32.0     # del piso a su borde
const TORCH_UP := 58.0
const PRINT := Color(0.09, 0.07, 0.05, 0.75)

var ruin: RuinData
var is_tall: Callable   # si en una pared se puede colgar algo


func _ready() -> void:
	y_sort_enabled = true
	_dress_door()
	_dress_deepest()
	var roots := RootTangle.new()
	roots.room = ruin.rooms[RuinPlan.Room.LOOSE]
	roots.walls = RuinData.spread(_free_walls(RuinPlan.Room.LOOSE), 3)
	add_child(roots)
	var water := FloodedFloor.new()
	water.area = ruin.rooms[RuinPlan.Room.BELOW]
	add_child(water)
	for spot in RuinData.spread(ruin.wall_spots(RuinPlan.Room.BELOW, false), 3):
		_put_bones(spot)
	_hang_relief("relief_2", RuinPlan.Room.HALFWAY, 2, 0)   # la flor que abre la raíz madre
	_hang_relief("relief_3", RuinPlan.Room.BELOW, 2, 0)
	_hang_relief("relief_1", RuinPlan.Room.DEEPEST, 4, 1)
	_hang_relief("relief_3", RuinPlan.Room.DEEPEST, 4, 2)
	var hall := ruin.halls[RuinPlan.Hall.ROLLING].ends
	for part: float in [0.18, 0.86]:
		_hang_torch(hall[0].lerp(hall[1], part))
	_open_way_out()


# Dos estatuas, dos braseros, alguien que no salió, y sus huellas hacia adentro
func _dress_door() -> void:
	var places := ruin.statues()
	for i in places.size():
		if i == RuinData.GUARDED and ruin.type.guardian != null:
			continue   # esa no es una estatua cualquiera
		if i in [0, places.size() - 1]:
			_put_torch(places[i])
		else:
			_put_statue(places[i])
	var front := ruin.wall_spots(RuinPlan.Room.DOOR, false)
	if front.size() > ruin.wall_spots(RuinPlan.Room.DOOR, true).size():
		_put_bones(front[front.size() - 1], true)
	var prints := Node2D.new()
	prints.z_index = -3
	prints.draw.connect(_draw_prints.bind(prints))
	add_child(prints)


# El altar se ve de lejos: cuatro fuegos alrededor
func _dress_deepest() -> void:
	for spot in RuinData.spread(ruin.wall_spots(RuinPlan.Room.DEEPEST, true), RuinData.FIRES):
		_put_torch(spot)


func _draw_prints(on: Node2D) -> void:
	var from := ruin.arrival
	var to: Vector2 = ruin.halls[RuinPlan.Hall.ROLLING].ends[0].lerp(ruin.halls[RuinPlan.Hall.ROLLING].ends[1], 0.45)
	var along := from.direction_to(to)
	for i in floori(from.distance_to(to) / 0.55):
		var place := from + along * i * 0.55 + along.orthogonal() * (0.13 if i % 2 == 0 else -0.13)
		if ruin.is_floor(place):
			var spot := IsoProjection.to_screen(place)
			var step := IsoProjection.to_screen(along * 0.13)
			on.draw_line(spot - step, spot + step, PRINT, 4)


func _put_torch(place: Vector2) -> void:
	_put(TorchView.new(), place)


func _put_statue(place: Vector2) -> void:
	_put(StoneWork.stand("entrance_statue_2", STATUE_SINK), place)


# Tallados en las paredes del fondo, arriba de donde pasa la gente
func _hang_relief(name_of: String, room: RuinPlan.Room, count: int, which: int) -> void:
	var spots := RuinData.spread(_free_walls(room), count)
	if which < spots.size():
		StoneWork.hang(self, name_of, RuinData.foot_of_wall(ruin.rooms[room], spots[which]), RuinData.is_on_top_wall(ruin.rooms[room], spots[which]), RELIEF_UP)


func _free_walls(room: RuinPlan.Room) -> PackedVector2Array:
	var area := ruin.rooms[room]
	return PackedVector2Array(Array(ruin.wall_spots(room, true)).filter(func(spot: Vector2) -> bool:
		return is_tall.call(RuinData.foot_of_wall(area, spot), RuinData.is_on_top_wall(area, spot))))


# En la pared que queda atrás de un pasillo
func _hang_torch(place: Vector2) -> void:
	var hall := ruin.halls[RuinPlan.Hall.ROLLING].ends
	var is_left := absf(hall[1].x - hall[0].x) > absf(hall[1].y - hall[0].y)
	var back := Vector2.UP if is_left else Vector2.LEFT
	while ruin.is_floor(place):
		place += back * 0.25
	var foot := Vector2(place.x, ceilf(place.y)) if is_left else Vector2(ceilf(place.x), place.y)
	var torch := StoneWork.put(self, StoneWork.picture("wall_torch"), IsoProjection.to_screen(foot) + Vector2.UP * TORCH_UP)
	torch.flip_h = is_left
	var light := TorchView.new()
	light.is_hung = true
	light.energy = 0.9
	light.position = torch.position + Vector2.DOWN * TORCH_UP * 0.6
	add_child(light)


# Si la salida queda en una pared que se ve de frente, se ve el marco
func _open_way_out() -> void:
	var out := ruin.way_out - ruin.arrival
	out = Vector2(signf(out.x), 0) if absf(out.x) > absf(out.y) else Vector2(0, signf(out.y))
	if out.dot(Vector2.ONE) < 0:
		StoneWork.hang(self, "door_open", ruin.way_out + out * 0.5, out.y < 0)


func _put_bones(place: Vector2, has_backpack := false) -> void:
	var bones := BonePile.new()
	bones.has_backpack = has_backpack
	bones.look = hash(place)
	bones.position = IsoProjection.to_screen(place)
	add_child(bones)


func _put(thing: Node2D, place: Vector2) -> void:
	thing.position = IsoProjection.to_screen(place)
	var body := StaticBody2D.new()
	var shape := CollisionPolygon2D.new()
	shape.polygon = IsoProjection.circle_to_screen(BODY)
	body.add_child(shape)
	thing.add_child(body)
	add_child(thing)

