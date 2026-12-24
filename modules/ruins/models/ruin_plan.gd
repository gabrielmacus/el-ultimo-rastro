class_name RuinPlan
extends RefCounted
## El plano de una ruina: una ronda de salas y una más abajo, en el medio. Al fondo se llega por la sala que se cierra; cuando ese paso
## se derrumba se abre el otro lado de la ronda, así que siempre se sale. La semilla decide los tamaños, los largos y para dónde mira todo.
##
##   puerta ═══ piedra ═══ mitad de camino
##     ║          ·rajada·        ║
##     ║         [ abajo ]   se cierra
##     ║            ║             ║
##   flojo ═══════╝             fondo
##     ╚══ galería larga, tapada ══╝

const SIZE := 44      # celdas de lado
const EDGE := 4
const WIDE := 2       # metros de ancho de un pasillo
const GAP := 3        # metros de pared entre la sala de abajo y las demás, por lo menos
const CLOSING := Vector2i(10, 6)   # celdas: de pared a pared, y de puerta a puerta
const DOORWAY := 3    # metros de pasillo de cada lado de esa sala
const LEVERS: Array[Vector2] = [Vector2(-1.75, 2.45), Vector2(1.75, 2.45), Vector2(1.75, -2.45)]   # metros desde el medio
const COLUMN := Vector2(-2.1, 0)
const GALLERY := 3    # metros de ancho de la galería por la que se escapa
const OUT := 0.45     # metros de la pared donde está la puerta: tocándola se sale
const NICHES: Array[float] = [0.3, 0.68]   # en qué parte del largo hay un hueco donde meterse

enum Room { DOOR, HALFWAY, DEEPEST, LOOSE, BELOW, CLOSING }
enum Hall { ROLLING, BACK, FAR, DOWN, IN, OUT }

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
	var across := _random.randi_range(10, 12)
	var halfway := Rect2i(door.end.x + across, EDGE, _random.randi_range(5, 6), _random.randi_range(5, 6))
	var side := halfway.position.x + _random.randi_range(1, 2)
	var closing := Rect2i(Vector2i(side + WIDE / 2 - CLOSING.x / 2, halfway.end.y + DOORWAY), CLOSING)
	var loose := Rect2i(EDGE, closing.end.y + DOORWAY, left, 6)
	var down := loose.position.y - door.end.y
	var deepest := Rect2i(halfway.position.x, loose.position.y, 7, 7)
	below.position.y = loose.position.y - GAP - below.size.y
	for room: Rect2i in [door, halfway, deepest, loose, below, closing]:
		_dig(room)
		ruin.rooms.append(_place_rect(Rect2(room)))

	var top := door.position.y + 1
	var rolling := _hall(Room.DOOR, Room.HALFWAY, Rect2i(door.end.x, top, across, WIDE), true)
	rolling.rolls = true
	_niches(door.end.x, across, top - 1)
	_hall(Room.DOOR, Room.LOOSE, Rect2i(EDGE, door.end.y, WIDE, down), false)
	_lay_gallery(deepest, loose)
	_hall(Room.LOOSE, Room.BELOW, Rect2i(below.position.x, below.end.y, WIDE, GAP), false)
	_hall(Room.HALFWAY, Room.CLOSING, Rect2i(side, halfway.end.y, WIDE, DOORWAY), false)
	var deep := _hall(Room.CLOSING, Room.DEEPEST, Rect2i(side, closing.end.y, WIDE, DOORWAY), false)
	_close(deep, Rect2i(side, closing.end.y + 1, WIDE, 2))
	if ruin.type.walls != null:
		_lay_chamber(closing, side)

	# La pared rajada, entre la sala de abajo y el pasillo de la piedra
	var shaft := Rect2i(below.end.x - WIDE, top + WIDE, WIDE, below.position.y - top - WIDE)
	_dig(Rect2i(shaft.position + Vector2i(0, 1), shaft.size - Vector2i(0, 1)))
	for i in WIDE:
		ruin.crack.append(_cell(shaft.position + Vector2i(i, 0)))

	ruin.way_out = _place(Vector2(EDGE + OUT, door.end.y - 2))
	ruin.arrival = _place(Vector2(EDGE + 1.9, door.end.y - 2))
	ruin.landing = _place(Vector2(below.position) + Vector2(1.5, below.size.y - 1.5))
	_put(ruin.type.halfway, Vector2(halfway.get_center()) + Vector2(0.5, 0.5))
	_put(ruin.type.deepest, Vector2(deepest.get_center()) + Vector2(1.5, 0.5))
	_put(ruin.type.below, Vector2(below.position) + Vector2(4.5, 1.2))
	if ruin.type.belongings != null:
		ruin.treasures.append(TreasureData.new(0, ruin.type.belongings, ruin.remains()))
	ruin.spare_floors = PackedVector2Array([
		_place(Vector2(deepest.position.x + 1.9, deepest.end.y + 5)), _place(Vector2(loose.end.x + 1, deepest.end.y + 1.9))])


## Las losas flojas de siempre: en la sala que lleva su nombre.
func loose_floors() -> PackedVector2Array:
	var room := _ruin.rooms[Room.LOOSE]
	var far: HallData = _ruin.halls[Hall.FAR]
	var found := PackedVector2Array()
	var middle := room.get_center()
	var along := (far.ends[-1] - middle).normalized()
	for step: Vector2 in [along * 1.6, along.orthogonal() * 1.7 - along, -along.orthogonal() * 1.7 - along] as Array[Vector2]:
		var place := (middle + step).clamp(room.position + Vector2.ONE * 1.6, room.end - Vector2.ONE * 1.6)
		if _random.randf() < 0.75 and place.distance_to(_ruin.halls[Hall.BACK].ends[1]) > 1.8 and place.distance_to(_ruin.halls[Hall.DOWN].ends[0]) > 1.8 \
				and place.distance_to(far.ends[-1]) > 1.8:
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


# Baja, dobla para el lado de la puerta, sube, vuelve a doblar y sale a la sala floja: unos cuarenta metros para correr
func _lay_gallery(deepest: Rect2i, loose: Rect2i) -> void:
	var top := deepest.end.y
	var from := deepest.position.x + 1
	var turn := loose.end.x + 4
	var to := loose.position.x + 1
	_dig(Rect2i(from, top, GALLERY, 10))
	_dig(Rect2i(turn, top + 7, from + GALLERY - turn, GALLERY))
	_dig(Rect2i(turn, top + 1, GALLERY, 9))
	_dig(Rect2i(to, top + 1, turn + GALLERY - to, GALLERY))
	_dig(Rect2i(to, loose.end.y, GALLERY, top + 1 - loose.end.y))
	var gallery := HallData.new(Room.DEEPEST, Room.LOOSE)
	for corner: Vector2 in [Vector2(from, top - 1.5), Vector2(from, top + 7), Vector2(turn, top + 7), Vector2(turn, top + 1), Vector2(to, top + 1), Vector2(to, loose.end.y - 1.5)] as Array[Vector2]:
		gallery.ends.append(_place(corner + Vector2.ONE * GALLERY / 2))
	_ruin.halls.append(gallery)
	_close(gallery, Rect2i(from, top, GALLERY, 2))
	_seal(gallery)


# Tapado de entrada
func _seal(hall: HallData) -> void:
	hall.is_sealed = true
	hall.is_closed = true
	for cell in hall.plug:
		_ruin.map.set_terrain(cell, Terrain.Kind.THICKET)


# Las palancas van al lado de las puertas: es lo último que tapan las paredes
func _lay_chamber(area: Rect2i, door: int) -> void:
	var chamber := ChamberData.new()
	var middle := Vector2(area.position) + Vector2(area.size) / 2
	chamber.center = _place(middle)
	chamber.across = _turn.basis_xform(Vector2.RIGHT)
	chamber.along = _turn.basis_xform(Vector2.DOWN)
	chamber.half_wide = area.size.x / 2.0
	chamber.half_long = area.size.y / 2.0
	chamber.half = chamber.half_wide
	for x in area.size.x:
		for y in area.size.y:
			chamber.cells.append(_cell(area.position + Vector2i(x, y)))
	for i in WIDE:
		chamber.doors.append(_cell(Vector2i(door + i, area.position.y - 1)))
		chamber.doors.append(_cell(Vector2i(door + i, area.end.y)))
	var words := _ruin.type.signs.duplicate()
	var right := _random.randi_range(0, LEVERS.size() - 1)
	for i in LEVERS.size():
		var word: WordType = words.pop_at(_random.randi_range(0, words.size() - 1))
		chamber.mechanisms.append(MechanismData.new(word, _place(middle + LEVERS[i]), i == right))
	chamber.mechanisms.append(MechanismData.new(null, _place(middle + COLUMN)))
	_ruin.chamber = chamber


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


# Dada vuelta, espejada, o las dos cosas, pero la salida siempre en una pared del fondo: ahí se ve la puerta
func _any_turn() -> Transform2D:
	var side := 1 if _random.randf() < 0.5 else -1
	var turn := Transform2D(Vector2.RIGHT, Vector2.DOWN * side, Vector2.ZERO) if _random.randf() < 0.5 \
		else Transform2D(Vector2.DOWN, Vector2.RIGHT * side, Vector2.ZERO)
	var corner := Rect2(Vector2.ZERO, Vector2.ZERO).expand(turn * Vector2.ONE * SIZE)
	turn.origin = -corner.position
	return turn
