class_name RoomDressing
extends Node2D
## Lo que hace distinta a cada sala: la entrada con sus estatuas y las huellas de otro, la de las raíces, la inundada y la del
## altar. Es solo dibujo, y lo que es de piedra no se atraviesa.

const FROM_WALL := 0.5      # metros
const CLEAR := 1.7          # metros libres alrededor de cada paso
const BODY := 0.32          # metros
const TINTS: Dictionary[RuinPlan.Room, Color] = {
	RuinPlan.Room.DOOR: Color(0.95, 1.0, 0.95),
	RuinPlan.Room.HALFWAY: Color(0.86, 0.95, 1.1),
	RuinPlan.Room.DEEPEST: Color(1.08, 0.95, 0.82),
	RuinPlan.Room.LOOSE: Color(0.8, 0.95, 0.68),
	RuinPlan.Room.BELOW: Color(0.62, 0.8, 0.88),
	RuinPlan.Room.CLOSING: Color(1.05, 0.92, 0.85),
}
const PRINT := Color(0.09, 0.07, 0.05, 0.75)

var ruin: RuinData


func _ready() -> void:
	y_sort_enabled = true
	_dress_door()
	_dress_deepest()
	var roots := RootTangle.new()
	roots.room = ruin.rooms[RuinPlan.Room.LOOSE]
	roots.from = _some(wall_spots(ruin, RuinPlan.Room.LOOSE, false), 7)
	add_child(roots)
	var water := FloodedFloor.new()
	water.area = ruin.rooms[RuinPlan.Room.BELOW]
	add_child(water)
	for spot in _some(wall_spots(ruin, RuinPlan.Room.BELOW, false), 3):
		_put_bones(spot)


## Los lugares pegados a las paredes de una sala, lejos de los pasos. `behind`: solo las que quedan al fondo de la pantalla.
static func wall_spots(ruin: RuinData, which: RuinPlan.Room, behind: bool) -> PackedVector2Array:
	var room := ruin.rooms[which]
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
	var doors: PackedVector2Array = [ruin.way_out]
	for hall in ruin.halls:
		doors.append(hall.ends[0])
		doors.append(hall.ends[-1])
	var free := PackedVector2Array()
	for spot in spots:
		if Array(doors).all(func(door: Vector2) -> bool: return door.distance_to(spot) > CLEAR):
			free.append(spot)
	return free


# Dos estatuas, dos braseros, alguien que no salió, y sus huellas hacia adentro
func _dress_door() -> void:
	var spots := wall_spots(ruin, RuinPlan.Room.DOOR, true)
	var kinds := [_put_torch, _put_statue, _put_statue, _put_torch]
	var places := _some(spots, kinds.size())
	for i in places.size():
		(kinds[i] as Callable).call(places[i])
	var front := wall_spots(ruin, RuinPlan.Room.DOOR, false)
	if front.size() > spots.size():
		_put_bones(front[front.size() - 1])
	var prints := Node2D.new()
	prints.z_index = -3
	prints.draw.connect(_draw_prints.bind(prints))
	add_child(prints)


# El altar se ve de lejos: cuatro fuegos alrededor
func _dress_deepest() -> void:
	for spot in _some(wall_spots(ruin, RuinPlan.Room.DEEPEST, true), 3):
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
	var statue := StoneFigure.new()
	statue.is_mirrored = hash(place) % 2 == 0
	_put(statue, place)


func _put_bones(place: Vector2) -> void:
	var bones := BonePile.new()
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


# Repartidos a lo largo de la pared
static func _some(spots: PackedVector2Array, count: int) -> PackedVector2Array:
	var chosen := PackedVector2Array()
	for i in mini(count, spots.size()):
		chosen.append(spots[roundi((i + 0.5) * spots.size() / mini(count, spots.size()) - 0.5)])
	return chosen
