class_name RuinView
extends Node2D
## Una ruina por dentro: el piso, las paredes y lo que hay para sacar. Las paredes de adelante se ven cortadas, para que nunca tapen
## a quien camina.

const ALL := &"ruin_views"
const TALL := 97.0        # píxeles de alto de una pared: dos metros y medio
const SHADED := Color(0.84, 0.84, 0.88)   # la cara que da menos a la luz
const TOP := Color(0.95, 0.92, 0.88)      # lo de arriba: su dibujo ya es oscuro
const FADES: Array[float] = [1.0, 0.8, 0.42, 0.12]   # la piedra se pierde en lo oscuro, a tantas celdas del piso
const LOW := 8.0          # píxeles: lo más baja que se ve una pared
const RIM := Color("6a604f")
const CHUNK := 8          # celdas de cada pedazo que se dibuja junto: así cada luz pesa solo donde llega
const CRACKED := 55.0     # píxeles de alto de la pared rajada: más baja que las otras, así se ve que ahí hay algo
const MURAL_APART := 1.4   # metros entre una y otra
const MURAL_HIDES := Vector2(48, 64)   # píxeles: lo que tapa para cada lado y para arriba
const MURAL_OUT := 0.2     # metros más lejos de la pared que lo demás: es ancha
const EDGE := 0.55         # metros: hasta dónde se oscurece el piso contra una pared
const EDGE_DARK := 0.6
const FOOT_HIGH := 20.0    # píxeles: y hasta qué alto la pared, contra el piso
const FOOT_DARK := 0.5

var ruin: RuinData
var pictures: Dictionary[TreasureType, Texture2D] = {}
var rubble: Array[Texture2D] = []
var explorer: Node2D
var chamber_view: ChamberView   # nula si no hay sala que se cierre

var _walls := StaticBody2D.new()
var _lit: LitPlace   # de dónde salen las sombras acá adentro
var _chunks: Array[Node2D] = []
var _stones: Array[Node] = []
var _cracked: Sprite2D   # la pared rajada
var _treasures: Dictionary[int, Node2D] = {}


func _ready() -> void:
	y_sort_enabled = true
	add_to_group(ALL)
	add_child(_walls)
	_lay_floor()
	var dressing := RoomDressing.new()
	dressing.ruin = ruin
	dressing.is_tall = _is_tall
	add_child(dressing)
	add_child(glow(IsoProjection.to_screen(ruin.way_out), 1.5, Color(0.85, 0.95, 0.8), 0.7))
	for treasure in ruin.treasures:
		_show_treasure(treasure)
	if ruin.chamber != null:
		chamber_view = ChamberView.new()
		var chamber := chamber_view
		chamber.chamber = ruin.chamber
		chamber.origin = ruin.origin
		chamber.is_tall = _is_tall
		add_child(chamber)
		_show_murals()
	if not ruin.crack.is_empty():
		var is_left := ruin.crack[0].y == ruin.crack[-1].y
		var foot := ruin.origin + Vector2(ruin.crack[0] + ruin.crack[-1]) / 2 + (Vector2(0.5, 1) if is_left else Vector2(1, 0.5))
		_cracked = StoneWork.put(self, StoneWork.picture("cracked_wall_left" if is_left else "cracked_wall_right"), IsoProjection.to_screen(foot) + Vector2.UP * CRACKED / 2)
		StoneWork.tie(_cracked, foot, is_left)
	_build_walls()
	_light_shadows()


func _exit_tree() -> void:
	var layer := ShadowLayer.under(self)
	if layer != null and _lit != null:
		layer.leave_dark(_lit)


func _light_shadows() -> void:
	var layer := ShadowLayer.under(self)
	if layer == null:
		return
	var lamps := PackedVector2Array([ruin.way_out])   # por la puerta también entra luz
	for lamp in find_children("*", "TorchView", true, false):
		lamps.append(IsoProjection.to_world((lamp as Node2D).global_position))
	_lit = LitPlace.new(ruin.bounds(), lamps)
	layer.light_inside(_lit)


# En la sala de antes están los mismos signos, cada uno con lo que nombra: a quien mira le alcanza
func _show_murals() -> void:
	var spots := _mural_spots()
	var words: Array[WordType] = []
	for mechanism in ruin.chamber.mechanisms:
		if not mechanism.is_column():
			words.append(mechanism.word)
	words.sort_custom(func(one: WordType, other: WordType) -> bool: return one.id < other.id)   # que el orden no diga nada
	for i in words.size():
		var stone := SignStone.new()
		stone.word = words[i]
		stone.shows_picture = true
		var spot := spots[i]
		if spot in ruin.wall_spots(RuinPlan.Room.HALFWAY, true):
			spot += RuinData.foot_of_wall(ruin.rooms[RuinPlan.Room.HALFWAY], spot).direction_to(spot) * MURAL_OUT
		add_child(StoneWork.solid(stone, spot, StoneWork.slab_base(SignStone.WIDE_HALF)))


# Contra las paredes del fondo si entran, y si no, contra las de adelante. Separadas, y sin tapar lo que se saca
func _mural_spots() -> PackedVector2Array:
	var spots := ruin.wall_spots(RuinPlan.Room.HALFWAY, true)
	spots.append_array(ruin.wall_spots(RuinPlan.Room.HALFWAY, false).slice(spots.size()))
	var found := PackedVector2Array()
	for spot in spots:
		if Array(found).all(func(other: Vector2) -> bool: return other.distance_to(spot) >= MURAL_APART) \
				and ruin.treasures.all(func(treasure: TreasureData) -> bool: return not _hides(spot, treasure.position)):
			found.append(spot)
	return found


# Si una piedra puesta en un lugar taparía lo que hay en otro
func _hides(spot: Vector2, other: Vector2) -> bool:
	var apart := IsoProjection.to_screen(spot - other)
	return absf(apart.x) < MURAL_HIDES.x and apart.y > -16 and apart.y < MURAL_HIDES.y


## Se derrumbó o se abrió algo.
func change(place: Vector2, is_open: bool) -> void:
	for chunk in _chunks:
		chunk.queue_redraw()
	_build_walls()
	if is_open:
		if ruin.crack.is_empty() and _cracked != null:
			_cracked.queue_free()
			_cracked = null
		return
	for hall in ruin.halls:
		if not hall.is_closed:
			continue
		for cell in hall.plug:
			var spot := ruin.origin + Vector2(cell) + Vector2(0.5, 0.5)
			if spot.distance_to(place) < 3:
				_drop_stone(spot)


## Empieza a caerse.
func collapse() -> void:
	var view := CollapseView.new()
	view.ruin = ruin
	view.rubble = rubble
	view.explorer = explorer
	add_child(view)


func show_taken(treasure: TreasureData) -> void:
	var shape := _treasures[treasure.id].get_node("Shape") as StillSprite
	if treasure.type.brings_down:
		shape.pictures = [StoneWork.picture("altar" if treasure.is_taken else "altar_mask")]
	elif not treasure.type.is_left_behind:   # la mochila revisada sigue ahí
		shape.visible = not treasure.is_taken
		if treasure.type.base > 0:
			(_treasures[treasure.id].get_node("Body/Base") as CollisionPolygon2D).set_deferred(&"disabled", treasure.is_taken)
	(_treasures[treasure.id].get_node("Light") as Node2D).visible = not treasure.is_taken


func _show_treasure(treasure: TreasureData) -> void:
	var spot := Node2D.new()
	spot.position = IsoProjection.to_screen(treasure.position)
	# Lo que sostiene la ruina está en un altar, y es un solo dibujo con él
	var shape := StoneWork.stand("altar_mask") if treasure.type.brings_down else StoneWork.stood([pictures[treasure.type]], 0)
	shape.name = "Shape"
	spot.add_child(shape)
	var light := glow(Vector2.ZERO, 0.55, Color(0.75, 0.85, 1.0), 0.7)
	light.name = "Light"
	spot.add_child(light)
	if treasure.type.is_left_behind:
		light.energy = 0.45
	if treasure.type.base > 0:
		StoneWork.solid(spot, treasure.position, PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)].map(
			func(corner: Vector2) -> Vector2: return IsoProjection.to_screen(corner * treasure.type.base))))
	add_child(spot)
	_treasures[treasure.id] = spot
	TargetView.show_as(OfferTreasuresHandler.KIND, treasure.id, shape)
	show_taken(treasure)


static func glow(place: Vector2, wide: float, tint: Color, energy: float) -> PointLight2D:
	var light := PointLight2D.new()
	var glow := GradientTexture2D.new()
	glow.gradient = Gradient.new()
	glow.gradient.set_color(0, Color.WHITE)
	glow.gradient.set_color(1, Color.BLACK)
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1, 0.5)
	glow.width = 128
	glow.height = 128
	light.texture = glow
	light.position = place
	light.scale = Vector2(2, 1) * wide
	light.color = tint
	light.energy = energy
	return light


func _drop_stone(spot: Vector2) -> void:
	var stone := _pile_stone(spot)
	stone.position.y -= 40
	stone.create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT) \
		.tween_property(stone, "position:y", stone.position.y + 40, 0.45)
	_stones.append(stone)


func _pile_stone(spot: Vector2) -> StillSprite:
	var stone := StoneWork.stood(rubble, hash(spot) % rubble.size())
	stone.position = IsoProjection.to_screen(spot)
	add_child(stone)
	return stone


# Las celdas de pared que tocan el piso, juntas de a filas: así no hay esquinitas donde engancharse
func _build_walls() -> void:
	for old in _walls.get_children():
		old.queue_free()
	for y in ruin.map.size:
		var from := -1
		for x in ruin.map.size + 1:
			var blocks := x < ruin.map.size and _is_wall(Vector2i(x, y)) and _touches_floor(Vector2i(x, y))
			if blocks and from < 0:
				from = x
			elif not blocks and from >= 0:
				_add_block(Rect2(from, y, x - from, 1))
				from = -1


func _add_block(area: Rect2) -> void:
	var collision := CollisionPolygon2D.new()
	collision.polygon = PackedVector2Array([
		area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y),
	].map(func(corner: Vector2) -> Vector2: return IsoProjection.to_screen(ruin.origin + corner)))
	_walls.add_child(collision)


func _is_wall(cell: Vector2i) -> bool:
	# Las que se mueven no son de la ruina: las dibuja ChamberView
	return not ruin.map.is_walkable(cell) and not (ruin.chamber != null and cell in ruin.chamber.cells)


func _touches_floor(cell: Vector2i) -> bool:
	for x in range(-1, 2):
		for y in range(-1, 2):
			if not _is_wall(cell + Vector2i(x, y)):
				return true
	return false


# A cuántas celdas está el piso más cercano. Las del piso, 0
func _depth(cell: Vector2i) -> int:
	for far in FADES.size():
		for x in range(-far, far + 1):
			for y in range(-far, far + 1):
				if maxi(absi(x), absi(y)) == far and not _is_wall(cell + Vector2i(x, y)):
					return far
	return FADES.size()


# Una luz por esquina de la celda, de arriba a la izquierda en redondo: el promedio de las cuatro que se tocan ahí
func _corner_shades(cell: Vector2i, of: Callable) -> PackedColorArray:
	var shades := PackedColorArray()
	for corner: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.DOWN]:
		var sum := Color(0, 0, 0, 0)
		for other: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP, -Vector2i.ONE]:
			sum += of.call(cell + corner + other) as Color
		shades.append(sum / 4)
	return shades


func _shade_at(cell: Vector2i) -> Color:
	var depth := _depth(cell)
	var light := FADES[depth] if depth < FADES.size() else 0.0
	return Color(light, light, light)


func _lay_floor() -> void:
	var across := ceili(float(ruin.map.size) / CHUNK)
	for sum in across * 2 - 1:
		for x in range(maxi(0, sum - across + 1), mini(sum, across - 1) + 1):
			var chunk := Node2D.new()
			chunk.z_index = -3
			chunk.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			chunk.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			chunk.draw.connect(_draw_chunk.bind(chunk, Vector2i(x, sum - x) * CHUNK))
			add_child(chunk)
			_chunks.append(chunk)


# Primero el piso, y encima, de atrás para adelante, las paredes que quedan detrás de alguien
func _draw_chunk(canvas: Node2D, from: Vector2i) -> void:
	var dry := Mosaic.new()
	var wet := Mosaic.new()
	var walls := Mosaic.new()
	walls.blank = StoneWork.blank()
	for sum in CHUNK * 2 - 1:
		for x in range(maxi(0, sum - CHUNK + 1), mini(sum, CHUNK - 1) + 1):
			var cell := from + Vector2i(x, sum - x)
			if not _is_wall(cell):
				_draw_flag(wet if _is_in(RuinPlan.Room.BELOW, cell) else dry, cell)
				_draw_edges(walls, cell)
			elif _depth(cell) < FADES.size():
				_draw_wall(walls, cell)
	dry.draw(canvas, StoneWork.FLOOR)
	wet.draw(canvas, StoneWork.FLOODED)
	walls.draw(canvas, StoneWork.walls())


func _corner(at: Vector2) -> Vector2:
	return IsoProjection.to_screen(ruin.origin + at)


func _quad(cell: Vector2i, inset: float, up := 0.0) -> PackedVector2Array:
	var from := Vector2(cell) + Vector2.ONE * inset
	var to := Vector2(cell) + Vector2.ONE * (1 - inset)
	return PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)].map(
		func(corner: Vector2) -> Vector2: return _corner(corner) + Vector2.UP * up))


func _draw_flag(on: Mosaic, cell: Vector2i) -> void:
	var here := Vector2(cell)
	on.polygon(_quad(cell, 0), Color.WHITE, PackedVector2Array(
		[here, here + Vector2.RIGHT, here + Vector2.ONE, here + Vector2.DOWN].map(StoneWork.floor_part)), _corner_shades(cell, _tint_at))


# Contra las paredes el piso se va oscureciendo: sin eso, parece que no se tocan
func _draw_edges(on: Mosaic, cell: Vector2i) -> void:
	var middle := Vector2(cell) + Vector2.ONE / 2
	for side: Vector2i in [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]:
		if not _is_wall(cell + side):
			continue
		var out := Vector2(side)
		var along := out.orthogonal() / 2
		var edge := middle + out / 2
		on.polygon(PackedVector2Array([edge - along, edge + along, edge + along - out * EDGE, edge - along - out * EDGE].map(_corner)), Color.WHITE,
			PackedVector2Array(), [Color(StandingBase.INK, EDGE_DARK), Color(StandingBase.INK, EDGE_DARK), Color(StandingBase.INK, 0), Color(StandingBase.INK, 0)])
	# Donde la pared termina, lo oscuro da la vuelta a la esquina
	for turn: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
		if not _is_wall(cell + turn) or _is_wall(cell + Vector2i(turn.x, 0)) or _is_wall(cell + Vector2i(0, turn.y)):
			continue
		var corner := middle + Vector2(turn) / 2
		var back := -Vector2(turn) * EDGE
		on.polygon(PackedVector2Array([corner, corner + Vector2(back.x, 0), corner + back, corner + Vector2(0, back.y)].map(_corner)), Color.WHITE,
			PackedVector2Array(), [Color(StandingBase.INK, EDGE_DARK), Color(StandingBase.INK, 0), Color(StandingBase.INK, 0), Color(StandingBase.INK, 0)])


## De qué color es la piedra del piso en un lugar, en metros: lo que se apoya ahí va del mismo.
static func tint_of(tree: SceneTree, place: Vector2) -> Color:
	for view: RuinView in tree.get_nodes_in_group(ALL):
		if view.ruin.bounds().has_point(place):
			return view._tint_at(view.ruin.cell_at(place))
	return Color.WHITE


# Cada sala tiene su piedra, y de una a otra cambia de a poco
func _tint_at(cell: Vector2i) -> Color:
	for room in RoomDressing.TINTS:
		if _is_in(room, cell):
			return RoomDressing.TINTS[room]
	return Color.WHITE


func _is_in(room: RuinPlan.Room, cell: Vector2i) -> bool:
	return ruin.rooms[room].has_point(ruin.origin + Vector2(cell) + Vector2(0.5, 0.5))


func _draw_wall(on: Mosaic, cell: Vector2i) -> void:
	var tall := _wall_height(cell)
	var here := Vector2(cell)
	# Las caras se ven donde lo de adelante es más bajo, sea piso u otra pared
	if tall > _wall_height(cell + Vector2i.DOWN):     # la que mira abajo a la izquierda
		draw_face(on, _corner(here + Vector2(0, 1)), _corner(here + Vector2(1, 1)), tall, true, cell.x)
	if tall > _wall_height(cell + Vector2i.RIGHT):
		draw_face(on, _corner(here + Vector2(1, 1)), _corner(here + Vector2(1, 0)), tall, false, -cell.y)
	on.polygon(_quad(cell, 0, tall), TOP, in_corners(StoneWork.top_part(cell)), _corner_shades(cell, _shade_at))
	# El canto iluminado de lo que da al piso
	var top := _quad(cell, 0, tall)
	for edge: Array in [[Vector2i.UP, 0, 1], [Vector2i.RIGHT, 1, 2], [Vector2i.DOWN, 2, 3], [Vector2i.LEFT, 3, 0]]:
		if not _is_wall(cell + (edge[0] as Vector2i)):
			var from := top[edge[1] as int]
			var to := top[edge[2] as int]
			var more := from.direction_to(to)   # un píxel más, para que no queden dientes entre una celda y otra
			on.line(from - more, to + more, RIM, 2)


# Las que se ven de frente llegan hasta arriba; el resto queda cortado bajito. El piso, 0
func _wall_height(cell: Vector2i) -> float:
	if not _is_wall(cell):
		return 0.0
	if cell in ruin.crack:
		return CRACKED
	var faces := not _is_wall(cell + Vector2i.DOWN) or not _is_wall(cell + Vector2i.RIGHT) or not _is_wall(cell + Vector2i.ONE)
	return _height_at(cell) if faces else LOW


## Si la pared que toca el piso ahí está entera, y tantas de cada lado también: para colgarle algo. `foot`: en metros.
func _is_tall(foot: Vector2, is_left: bool, beside := 1) -> bool:
	var cell := ruin.cell_at(foot + (Vector2.UP if is_left else Vector2.LEFT) * 0.5)
	var along := Vector2i.RIGHT if is_left else Vector2i.DOWN
	for i in range(-beside, beside + 1):
		var one := cell + along * i
		if not _is_wall(one) or _is_wall(one + (Vector2i.DOWN if is_left else Vector2i.RIGHT)) or _wall_height(one) < TALL:
			return false
	return true


# No más alta que lo que hay atrás: si no, taparía a quien pasa por el otro lado
func _height_at(cell: Vector2i) -> float:
	for back in range(1, 4):
		for side: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP]:
			if not _is_wall(cell - Vector2i.ONE * back + side):
				return clampf((back - 1) * 32.0 + LOW, LOW, TALL)
	return TALL


## Una cara de ladrillo, de un metro de largo o de una parte.
static func draw_face(on: Mosaic, from: Vector2, to: Vector2, tall: float, is_left: bool, along: int, wide := 1.0) -> void:
	var up := Vector2.UP * tall
	var part := StoneWork.wall_part(is_left, along, tall, wide)
	on.polygon(PackedVector2Array([from, to, to + up, from + up]), Color.WHITE if is_left else SHADED, PackedVector2Array(
		[Vector2(part.position.x, part.end.y), part.end, Vector2(part.end.x, part.position.y), part.position]))
	var foot := Vector2.UP * minf(FOOT_HIGH, tall)
	on.polygon(PackedVector2Array([from, to, to + foot, from + foot]), Color.WHITE, PackedVector2Array(),
		[Color(StandingBase.INK, FOOT_DARK), Color(StandingBase.INK, FOOT_DARK), Color(StandingBase.INK, 0), Color(StandingBase.INK, 0)])


## Las esquinas de un rectángulo, desde la de arriba a la izquierda, en redondo.
static func in_corners(area: Rect2) -> PackedVector2Array:
	return PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)])
