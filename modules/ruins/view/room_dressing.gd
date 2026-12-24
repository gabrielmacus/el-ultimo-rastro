class_name RoomDressing
extends Node2D
## Lo que hace distinta a cada sala: la entrada con sus estatuas y las huellas de otro, la de las raíces, la inundada y la del
## altar. Es solo dibujo, y lo que es de piedra no se atraviesa.

const MURAL := "Mural"      # el dibujo tallado que se puede mirar de cerca
const BODY := 0.32          # metros
const APART := 1.6          # metros entre algo de adorno y lo que importa
const TINTS: Dictionary[RuinPlan.Room, Color] = {
	RuinPlan.Room.DOOR: Color(0.95, 1.0, 0.95),
	RuinPlan.Room.HALFWAY: Color(0.86, 0.95, 1.1),
	RuinPlan.Room.DEEPEST: Color(1.08, 0.95, 0.82),
	RuinPlan.Room.LOOSE: Color(0.8, 0.95, 0.68),
	RuinPlan.Room.CLOSING: Color(1.05, 0.92, 0.85),
}
const RELIEF_UP := 32.0     # del piso a su borde
const TORCH_UP := 58.0
const SQUASHED_HIGH := 163.0  # píxeles de la imagen: el alto del tramo con pinchos y huesos
const SQUASHED_OUT := 10.0    # y cuánto asoman de más por abajo
const STRIDE := 0.62        # metros entre una huella y la otra
const FROM_SLAB := 1.75     # metros del medio de un montón de raíces a una losa floja
const FROM_ROOTS := 2.1     # y a otro montón

var ruin: RuinData
var is_tall: Callable   # si en una pared se puede colgar algo

var _spikes := Vector2.INF   # dónde toca el piso la pared con pinchos del pasillo


func _ready() -> void:
	y_sort_enabled = true
	_dress_door()
	_dress_deepest()
	var roots := RootTangle.new()
	roots.room = ruin.rooms[RuinPlan.Room.LOOSE]
	roots.walls = RuinData.spread(_free_walls(RuinPlan.Room.LOOSE), 3)
	roots.floors = _root_spots()
	add_child(roots)
	var water := FloodedFloor.new()
	water.area = ruin.rooms[RuinPlan.Room.BELOW]
	add_child(water)
	for spot in RuinData.spread(_clear_of(ruin.wall_spots(RuinPlan.Room.BELOW, false)), 3):
		_put_bones(ruin.from_front(RuinPlan.Room.BELOW, spot))
	_hang_relief("relief_2", RuinPlan.Room.HALFWAY, 2, 0)   # la flor que abre la raíz madre
	_hang_relief("relief_3", RuinPlan.Room.BELOW, 2, 0)
	var mural := _hang_relief("relief_1", RuinPlan.Room.DEEPEST, 4, 1)
	if mural != null:
		mural.name = MURAL
	_hang_relief("relief_3", RuinPlan.Room.DEEPEST, 4, 2)
	_show_what_waits()
	_put_still_body()
	var hall := ruin.halls[RuinPlan.Hall.ROLLING].ends
	for part: float in [0.2, 0.8]:
		_hang_torch(hall[0], hall[1], part)
	_open_way_out()
	var trail := GuardianTrail.new()
	trail.ruin = ruin
	add_child(trail)


# Dos estatuas, dos braseros, y las huellas hacia adentro del que no salió
func _dress_door() -> void:
	var places := ruin.statues()
	for i in places.size():
		if i == RuinData.GUARDED and ruin.type.guardian != null:
			continue   # esa no es una estatua cualquiera
		if i in [0, places.size() - 1]:
			_put_torch(places[i])
		else:
			_put_statue(places[i])
	var prints := Node2D.new()
	prints.z_index = -3
	prints.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	prints.draw.connect(_draw_prints.bind(prints))
	add_child(prints)


# El altar se ve de lejos: cuatro fuegos alrededor
func _dress_deepest() -> void:
	for spot in RuinData.spread(_clear_of(ruin.wall_spots(RuinPlan.Room.DEEPEST, true)), RuinData.FIRES):
		_put_torch(spot)


# Un pie y el otro, gastadas: unas se ven más que otras, y se van perdiendo
func _draw_prints(on: Node2D) -> void:
	var from := ruin.arrival
	var hall := ruin.halls[RuinPlan.Hall.ROLLING].ends
	var to := hall[0].lerp(hall[1], 0.45)
	var random := RandomNumberGenerator.new()
	random.seed = hash(from)
	var count := floori(from.distance_to(to) / STRIDE)
	for i in range(1, count):
		var along := from.direction_to(to).rotated(random.randf_range(-0.16, 0.16))
		var side := along.orthogonal()
		var is_right := i % 2 == 0
		var place := from + from.direction_to(to) * (i + random.randf_range(-0.12, 0.12)) * STRIDE + side * (0.15 if is_right else -0.15)
		if random.randf() < 0.16 or not ruin.is_floor(place):
			continue
		var print := StoneWork.picture("boot_print_right" if is_right else "boot_print_left")
		on.draw_set_transform_matrix(Transform2D(
			IsoProjection.to_screen(along / StoneWork.FLOOR_METRE), IsoProjection.to_screen(side / StoneWork.FLOOR_METRE), IsoProjection.to_screen(place)))
		on.draw_texture(print, -print.get_size() / 2, Color(Color.WHITE, random.randf_range(0.75, 1.0) * (1 - 0.6 * i / count)))


func _put_torch(place: Vector2) -> void:
	_put(TorchView.new(), place)


func _put_statue(place: Vector2) -> void:
	_put(StoneWork.stand("entrance_statue_2"), place)


# Tallados en las paredes del fondo, arriba de donde pasa la gente
func _hang_relief(name_of: String, room: RuinPlan.Room, count: int, which: int) -> Sprite2D:
	var spots := RuinData.spread(_free_walls(room), count)
	if spots.is_empty():
		return null
	var spot := spots[mini(which, spots.size() - 1)]
	var relief := StoneWork.hang(self, name_of, RuinData.foot_of_wall(ruin.rooms[room], spot), RuinData.is_on_top_wall(ruin.rooms[room], spot), RELIEF_UP)
	return relief


func _free_walls(room: RuinPlan.Room) -> PackedVector2Array:
	var area := ruin.rooms[room]
	return PackedVector2Array(Array(ruin.wall_spots(room, true)).filter(func(spot: Vector2) -> bool:
		return is_tall.call(RuinData.foot_of_wall(area, spot), RuinData.is_on_top_wall(area, spot))))


# En la pared que queda atrás de un pasillo, lo más cerca que se pueda de esa parte de su largo. Si no hay una entera, en ninguna
func _hang_torch(from: Vector2, to: Vector2, part: float) -> void:
	var is_left := absf(to.x - from.x) > absf(to.y - from.y)
	var back := Vector2.UP if is_left else Vector2.LEFT
	for i in 12:
		var place := from.lerp(to, part) + from.direction_to(to) * 0.5 * ceili(i / 2.0) * (1 if i % 2 == 0 else -1)
		place = ruin.origin + Vector2(ruin.cell_at(place)) + Vector2(0.5, 0.5)
		while ruin.is_floor(place):
			place += back
		var foot := place - back * 0.5
		if not is_tall.call(foot, is_left, 0) or foot.distance_to(_spikes) < APART:
			continue
		var torch := StoneWork.put(self, StoneWork.picture("wall_torch"), IsoProjection.to_screen(foot) + Vector2.UP * TORCH_UP)
		torch.flip_h = is_left
		StoneWork.hung(torch, foot, is_left)
		var light := TorchView.new()
		light.is_hung = true
		light.energy = 0.9
		light.position = torch.position + Vector2.DOWN * TORCH_UP * 0.6
		add_child(light)
		return


# Donde no moleste a los que viven ahí, a lo que se puede sacar, ni a quien cae de arriba
func _clear_of(spots: PackedVector2Array) -> PackedVector2Array:
	var taken: PackedVector2Array = [ruin.landing]
	for treasure in ruin.treasures:
		taken.append(treasure.position)
	for dweller in ruin.dwellers:
		taken.append_array(dweller.places)
	return PackedVector2Array(Array(spots).filter(func(spot: Vector2) -> bool:
		return Array(taken).all(func(other: Vector2) -> bool: return other.distance_to(spot) > APART)))


# Las raíces se abren donde no tapan ninguna losa floja: tiene que verse cuál es
func _root_spots() -> PackedVector2Array:
	var room := ruin.rooms[RuinPlan.Room.LOOSE].grow(-1)
	var found := PackedVector2Array()
	for y in ceili(room.size.y * 2) + 1:
		for x in ceili(room.size.x * 2) + 1:
			var spot := room.position + Vector2(x, y) / 2
			if room.grow(0.01).has_point(spot) and found.size() < 3 \
					and Array(ruin.loose_floors).all(func(slab: Vector2) -> bool: return slab.distance_to(spot) > FROM_SLAB) \
					and Array(found).all(func(other: Vector2) -> bool: return other.distance_to(spot) > FROM_ROOTS):
				found.append(spot)
	return found


# El marco de la puerta: la salida siempre queda en una pared que se ve de frente
func _open_way_out() -> void:
	var out := ruin.way_out - ruin.arrival
	out = Vector2(signf(out.x), 0) if absf(out.x) > absf(out.y) else Vector2(0, signf(out.y))
	StoneWork.hang(self, "door_open", ruin.way_out + out * RuinPlan.OUT, out.y < 0)


# Camino a la sala que se cierra, en la primera pared entera que se ve de frente, desde el final del pasillo hacia atrás: unos
# pinchos ya cerrados, con alguien adentro
func _show_what_waits() -> void:
	if ruin.chamber == null:
		return
	var ends := ruin.halls[RuinPlan.Hall.ROLLING].ends
	var is_left := absf(ends[1].x - ends[0].x) > absf(ends[1].y - ends[0].y)
	var back := Vector2.UP if is_left else Vector2.LEFT
	var along := ends[1].direction_to(ends[0])
	for i in range(1, floori(ends[0].distance_to(ends[1]))):
		var middle := ends[1] + along * i
		var feet: Array[Vector2] = []
		for side: float in [-0.5, 0.5]:
			var place := middle + along * side
			while ruin.is_floor(place):
				place += back
			feet.append(place.floor() + (Vector2(0.5, 1) if is_left else Vector2(1, 0.5)))
		var foot := (feet[0] + feet[1]) / 2
		if absf((feet[0] - feet[1]).dot(back)) > 0.1 or not feet.all(func(one: Vector2) -> bool: return is_tall.call(one, is_left, 0)):
			continue
		_spikes = foot
		var squashed := StoneWork.picture("spike_wall_bones_left" if is_left else "spike_wall_bones_right")
		StoneWork.hung(StoneWork.put(self, squashed, IsoProjection.to_screen(foot) + Vector2.UP * (SQUASHED_HIGH / 2 - SQUASHED_OUT) * StoneWork.SIZE), foot, is_left) \
			.set_meta(&"wide", 2.0)   # el resto son pinchos, en el aire
		add_child(RuinView.glow(IsoProjection.to_screen(foot - back * 0.5), 0.9, TorchView.LIT, 0.8))
		return


# En la sala de los que duermen, uno que ya no: no respira ni le brilla nada. Así se nota cuáles sí
func _put_still_body() -> void:
	var best := Vector2.INF
	var free := 0.0
	for spot in _clear_of(ruin.wall_spots(RuinPlan.Room.LOOSE, true)):
		var nearest := INF   # lo más lejos que se pueda de los pasos y de las losas
		for hall in ruin.halls:
			nearest = minf(nearest, minf(hall.ends[0].distance_to(spot), hall.ends[-1].distance_to(spot)))
		for slab in ruin.loose_floors:
			nearest = minf(nearest, slab.distance_to(spot))
		if nearest > maxf(free, FROM_SLAB):
			free = nearest
			best = spot
	if best != Vector2.INF:
		_put(StoneWork.stood([load("res://modules/world/view/things/rooted_body_2.png")], 0), best)


func _put_bones(place: Vector2) -> void:
	var bones := BonePile.new()
	bones.look = hash(place)
	_put(bones, place)


func _put(thing: Node2D, place: Vector2) -> void:
	add_child(StoneWork.solid(thing, place, IsoProjection.circle_to_screen(BODY)))

