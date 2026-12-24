class_name RuinPlan
extends RefCounted
## El plano de una ruina: cuatro salas en ronda y una más abajo, en el medio. Como es una ronda, si se derrumba un paso siempre
## queda la otra vuelta. La semilla decide los tamaños, los largos y para dónde mira todo.
##
##   puerta ═══ piedra ═══ mitad de camino
##     ║          ·rajada·        ║
##     ║         [ abajo ]        ║
##   flojo ════ piedra ═════════ fondo

const SIZE := 38      # celdas de lado
const EDGE := 4
const WIDE := 2       # metros de ancho de un pasillo
const GAP := 3        # metros de pared entre la sala de abajo y las demás, por lo menos
const NICHES: Array[float] = [0.3, 0.68]   # en qué parte del largo hay un hueco donde meterse

enum Room { DOOR, HALFWAY, DEEPEST, LOOSE, BELOW }

var _random: RandomNumberGenerator
var _turn: Transform2D
var _ruin: RuinData


func _init(random: RandomNumberGenerator) -> void:
	_random = random


func lay(ruin: RuinData) -> void:
	_ruin = ruin
	ruin.map = MapData.new(SIZE)
	for x in SIZE:
		for y in SIZE:
			ruin.map.set_terrain(Vector2i(x, y), Terrain.Kind.THICKET)
	_turn = _any_turn()
	var left := _random.randi_range(7, 8)
	var door := Rect2i(EDGE, EDGE, left, _random.randi_range(5, 6))
	var below := Rect2i(EDGE + left - WIDE, 0, 6, _random.randi_range(4, 5))
	var down := GAP * 2 + 1 + below.size.y + _random.randi_range(1, 3)
	var across := _random.randi_range(9, 12)
	var halfway := Rect2i(door.end.x + across, EDGE, _random.randi_range(5, 6), _random.randi_range(5, 6))
	var loose := Rect2i(EDGE, door.end.y + down, left, 6)
	var deepest := Rect2i(halfway.position.x, loose.position.y, _random.randi_range(5, 6), _random.randi_range(5, 6))
	below.position.y = loose.position.y - GAP - below.size.y
	for room: Rect2i in [door, halfway, deepest, loose, below]:
		_dig(room)
		ruin.rooms.append(_place_rect(Rect2(room)))

	var top := door.position.y + 1
	var low := loose.position.y + 1
	var side := halfway.position.x + _random.randi_range(1, 2)
	var rolling := _hall(Room.DOOR, Room.HALFWAY, Rect2i(door.end.x, top, across, WIDE), true)
	rolling.rolls = true
	_close(rolling, Rect2i(halfway.position.x - 2, top, 2, WIDE))
	_niches(door.end.x, across, top - 1)
	var back := _hall(Room.DOOR, Room.LOOSE, Rect2i(EDGE, door.end.y, WIDE, down), false)
	_close(back, Rect2i(EDGE, door.end.y + down / 2, WIDE, 2))
	var deep := _hall(Room.HALFWAY, Room.DEEPEST, Rect2i(side, halfway.end.y, WIDE, deepest.position.y - halfway.end.y), false)
	_close(deep, Rect2i(side, (halfway.end.y + deepest.position.y) / 2, WIDE, 2))
	var far := _hall(Room.LOOSE, Room.DEEPEST, Rect2i(loose.end.x, low, deepest.position.x - loose.end.x, WIDE), true)
	far.rolls = true
	_close(far, Rect2i((loose.end.x + deepest.position.x) / 2, low, 2, WIDE))
	_niches(loose.end.x, deepest.position.x - loose.end.x, low + WIDE)
	_hall(Room.LOOSE, Room.BELOW, Rect2i(below.position.x, below.end.y, WIDE, GAP), false)

	# La pared rajada, entre la sala de abajo y el pasillo de la piedra
	var shaft := Rect2i(below.end.x - WIDE, top + WIDE, WIDE, below.position.y - top - WIDE)
	_dig(Rect2i(shaft.position + Vector2i(0, 1), shaft.size - Vector2i(0, 1)))
	for i in WIDE:
		ruin.crack.append(_cell(shaft.position + Vector2i(i, 0)))

	_dig(Rect2i(EDGE - 1, door.end.y - 3, 1, WIDE))
	ruin.way_out = _place(Vector2(EDGE - 0.5, door.end.y - 2))
	ruin.arrival = _place(Vector2(EDGE + 1.6, door.end.y - 2))
	ruin.landing = _place(Vector2(below.position) + Vector2(1.5, below.size.y - 1.5))
	_put(ruin.type.halfway, Vector2(halfway.get_center()) + Vector2(0.5, 0.5))
	_put(ruin.type.deepest, Vector2(deepest.end) - Vector2(1.5, 1.5))
	_put(ruin.type.below, Vector2(below.position) + Vector2(4.5, 1.2))
	ruin.spare_floors = PackedVector2Array([
		_place(Vector2(side + 1, deepest.position.y + 1.3)), _place(Vector2(deepest.position.x + 1.2, low + 1)),
		_place(Vector2(loose.position) + Vector2(1.2, 1.2))])


## Las losas flojas de siempre: en la sala que lleva su nombre y a mitad del pasillo del fondo.
func loose_floors() -> PackedVector2Array:
	var room := _ruin.rooms[Room.LOOSE]
	var far: HallData = _ruin.halls[3]
	var found := PackedVector2Array([far.ends[0].lerp(far.ends[1], 0.5)])
	var middle := room.get_center()
	var along := (far.ends[0] - middle).normalized()
	for step: Vector2 in [along * 1.6, along.orthogonal() * 1.7 - along, -along.orthogonal() * 1.7 - along] as Array[Vector2]:
		var place := (middle + step).clamp(room.position + Vector2.ONE, room.end - Vector2.ONE)
		if _random.randf() < 0.75 and place.distance_to(_ruin.halls[1].ends[1]) > 1.8 and place.distance_to(_ruin.halls[4].ends[0]) > 1.8:
			found.append(place)
	return found


func _hall(from: Room, to: Room, area: Rect2i, is_across: bool) -> HallData:
	_dig(area)
	var hall := HallData.new(from, to)
	var middle := Rect2(area).get_center()
	var reach := Vector2(area.size.x / 2.0, 0) if is_across else Vector2(0, area.size.y / 2.0)
	hall.ends = PackedVector2Array([_place(middle - reach), _place(middle + reach)])
	_ruin.halls.append(hall)
	return hall


func _close(hall: HallData, area: Rect2i) -> void:
	for x in area.size.x:
		for y in area.size.y:
			hall.plug.append(_cell(area.position + Vector2i(x, y)))


func _niches(from: int, length: int, row: int) -> void:
	for part in NICHES:
		_dig(Rect2i(from + roundi(length * part) - 1, row, WIDE, 1))


func _put(treasure: TreasureType, place: Vector2) -> void:
	if treasure != null:
		_ruin.treasures.append(TreasureData.new(0, treasure, _place(place)))


func _dig(area: Rect2i) -> void:
	for x in area.size.x:
		for y in area.size.y:
			_ruin.map.set_terrain(_cell(area.position + Vector2i(x, y)), Terrain.Kind.DIRT)


func _cell(cell: Vector2i) -> Vector2i:
	return Vector2i((_turn * (Vector2(cell) + Vector2(0.5, 0.5))).floor())


func _place(place: Vector2) -> Vector2:
	return _ruin.origin + _turn * place


func _place_rect(area: Rect2) -> Rect2:
	return Rect2(_place(area.position), Vector2.ZERO).expand(_place(area.end))


# Dada vuelta, espejada, o las dos cosas
func _any_turn() -> Transform2D:
	var x := Vector2.RIGHT if _random.randf() < 0.5 else Vector2.LEFT
	var y := Vector2.DOWN if _random.randf() < 0.5 else Vector2.UP
	var turn := Transform2D(x, y, Vector2.ZERO) if _random.randf() < 0.5 else Transform2D(y, x, Vector2.ZERO)
	var corner := Rect2(Vector2.ZERO, Vector2.ZERO).expand(turn * Vector2.ONE * SIZE)
	turn.origin = -corner.position
	return turn
