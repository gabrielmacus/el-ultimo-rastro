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
	roots.from = RuinData.spread(ruin.wall_spots(RuinPlan.Room.LOOSE, false), 7)
	add_child(roots)
	var water := FloodedFloor.new()
	water.area = ruin.rooms[RuinPlan.Room.BELOW]
	add_child(water)
	for spot in RuinData.spread(ruin.wall_spots(RuinPlan.Room.BELOW, false), 3):
		_put_bones(spot)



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
		_put_bones(front[front.size() - 1])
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

