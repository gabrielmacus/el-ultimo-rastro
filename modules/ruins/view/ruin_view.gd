class_name RuinView
extends Node2D
## Una ruina por dentro: el piso, las paredes y lo que hay para sacar. Las paredes de adelante se ven cortadas, para que nunca tapen
## a quien camina.

const TALL := 97.0        # píxeles de alto de una pared: dos metros y medio
const SHADED := Color(0.84, 0.84, 0.88)   # la cara que da menos a la luz
const TOP := Color("3a352d")
const RIM := Color("6a604f")
const CRACK := Color("17130f")
const CHUNK := 8          # celdas de cada pedazo que se dibuja junto: así cada luz pesa solo donde llega
const ALTAR_SINK := 18.5  # píxeles que asoma su esquina de adelante

var ruin: RuinData
var pictures: Dictionary[TreasureType, Texture2D] = {}
var rubble: Array[Texture2D] = []
var explorer: Node2D

var _walls := StaticBody2D.new()
var _chunks: Array[Node2D] = []
var _stones: Array[Node] = []
var _treasures: Dictionary[int, Node2D] = {}


func _ready() -> void:
	y_sort_enabled = true
	add_child(_walls)
	_lay_floor()
	var dressing := RoomDressing.new()
	dressing.ruin = ruin
	dressing.is_tall = _is_tall
	add_child(dressing)
	add_child(glow(IsoProjection.to_screen(ruin.way_out), 1.5, Color(0.85, 0.95, 0.8), 1.1))
	for treasure in ruin.treasures:
		_show_treasure(treasure)
	if ruin.chamber != null:
		var chamber := ChamberView.new()
		chamber.chamber = ruin.chamber
		chamber.origin = ruin.origin
		add_child(chamber)
		_show_murals()
	_build_walls()


# En la sala de antes están los mismos signos, cada uno con lo que nombra: a quien mira le alcanza
func _show_murals() -> void:
	var spots := ruin.wall_spots(RuinPlan.Room.HALFWAY, true)
	var words: Array[WordType] = []
	for mechanism in ruin.chamber.mechanisms:
		if not mechanism.is_column():
			words.append(mechanism.word)
	words.sort_custom(func(one: WordType, other: WordType) -> bool: return one.id < other.id)   # que el orden no diga nada
	for i in words.size():
		var stone := SignStone.new()
		stone.word = words[i]
		stone.shows_picture = true
		stone.position = IsoProjection.to_screen(spots[i * (spots.size() - 1) / (words.size() - 1)])
		add_child(stone)


## Se derrumbó o se abrió algo.
func change(place: Vector2, is_open: bool) -> void:
	for chunk in _chunks:
		chunk.queue_redraw()
	_build_walls()
	if is_open:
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
	else:
		shape.visible = not treasure.is_taken
		if treasure.type.base > 0:
			(_treasures[treasure.id].get_node("Body/Base") as CollisionPolygon2D).set_deferred(&"disabled", treasure.is_taken)
	(_treasures[treasure.id].get_node("Light") as Node2D).visible = not treasure.is_taken


func _show_treasure(treasure: TreasureData) -> void:
	var spot := Node2D.new()
	spot.position = IsoProjection.to_screen(treasure.position)
	var shape := StillSprite.new()
	shape.name = "Shape"
	shape.pictures = [pictures[treasure.type]]
	shape.has_shadow = false
	shape.material = StoneWork.plain()
	spot.add_child(shape)
	var light := glow(Vector2.ZERO, 0.55, Color(0.75, 0.85, 1.0), 0.7)
	light.name = "Light"
	spot.add_child(light)
	if treasure.type.brings_down:
		# Lo que sostiene la ruina está en un altar, y es un solo dibujo con él
		shape.pictures = [StoneWork.picture("altar_mask")]
		shape.look = 0
		shape.sink = ALTAR_SINK
	if treasure.type.base > 0:
		var body := StaticBody2D.new()
		body.name = "Body"
		var base := CollisionPolygon2D.new()
		base.name = "Base"
		base.polygon = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)].map(
			func(corner: Vector2) -> Vector2: return IsoProjection.to_screen(corner * treasure.type.base)))
		body.add_child(base)
		spot.add_child(body)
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
	var stone := StillSprite.new()
	stone.pictures = rubble
	stone.look = hash(spot) % rubble.size()
	stone.has_shadow = false
	stone.material = StoneWork.plain()
	stone.position = IsoProjection.to_screen(spot)
	add_child(stone)
	stone.position.y -= 40
	stone.create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT) \
		.tween_property(stone, "position:y", stone.position.y + 40, 0.45)
	_stones.append(stone)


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
			elif _touches_floor(cell):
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
	on.polygon(_quad(cell, 0), _tint_at(cell), PackedVector2Array(
		[here, here + Vector2.RIGHT, here + Vector2.ONE, here + Vector2.DOWN].map(StoneWork.floor_part)))


# Cada sala tiene su piedra
func _tint_at(cell: Vector2i) -> Color:
	for room in RoomDressing.TINTS:
		if _is_in(room, cell):
			return RoomDressing.TINTS[room]
	return Color.WHITE


func _is_in(room: RuinPlan.Room, cell: Vector2i) -> bool:
	return ruin.rooms[room].has_point(ruin.origin + Vector2(cell) + Vector2(0.5, 0.5))


func _draw_wall(on: Mosaic, cell: Vector2i) -> void:
	var faces_left := not _is_wall(cell + Vector2i.DOWN)    # la cara que mira abajo a la izquierda
	var faces_right := not _is_wall(cell + Vector2i.RIGHT)
	var corner := not faces_left and not faces_right and not _is_wall(cell + Vector2i.ONE)
	var tall := _height_at(cell) if faces_left or faces_right or corner else 0.0
	var here := Vector2(cell)
	if tall > 0:   # los costados que dan a otra pared más baja
		for side: Array in [[Vector2(0, 1), Vector2(1, 1)], [Vector2(1, 1), Vector2(1, 0)]]:
			var one := _corner(here + (side[0] as Vector2))
			var other := _corner(here + (side[1] as Vector2))
			on.polygon(PackedVector2Array([one, other, other + Vector2.UP * tall, one + Vector2.UP * tall]), TOP)
	if faces_left:
		_draw_face(on, _corner(here + Vector2(0, 1)), _corner(here + Vector2(1, 1)), tall, true, cell.x)
	if faces_right:
		_draw_face(on, _corner(here + Vector2(1, 1)), _corner(here + Vector2(1, 0)), tall, false, -cell.y)
	on.polygon(_quad(cell, -0.01, tall), TOP)
	# El canto iluminado de lo que da al piso
	var top := _quad(cell, 0, tall)
	for edge: Array in [[Vector2i.UP, 0, 1], [Vector2i.RIGHT, 1, 2], [Vector2i.DOWN, 2, 3], [Vector2i.LEFT, 3, 0]]:
		if not _is_wall(cell + (edge[0] as Vector2i)):
			on.line(top[edge[1] as int], top[edge[2] as int], RIM, 3)
	if cell in ruin.crack:
		_draw_crack(on, cell, tall)


## Si la pared que toca el piso ahí está entera, y las de al lado también: para colgarle algo.
func _is_tall(foot: Vector2, is_left: bool) -> bool:
	var cell := ruin.cell_at(foot + (Vector2.UP if is_left else Vector2.LEFT) * 0.5)
	var along := Vector2i.RIGHT if is_left else Vector2i.DOWN
	for i in range(-1, 2):
		var one := cell + along * i
		if not _is_wall(one) or _is_wall(one + (Vector2i.DOWN if is_left else Vector2i.RIGHT)) or _height_at(one) < TALL:
			return false
	return true


# No más alta que lo que hay atrás: si no, taparía a quien pasa por el otro lado
func _height_at(cell: Vector2i) -> float:
	for back in range(1, 4):
		for side: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.UP]:
			if not _is_wall(cell - Vector2i.ONE * back + side):
				return clampf((back - 1) * 32.0 + 8, 8, TALL)
	return TALL


static func _draw_face(on: Mosaic, from: Vector2, to: Vector2, tall: float, is_left: bool, along: int) -> void:
	var up := Vector2.UP * tall
	var part := StoneWork.wall_part(is_left, along, tall)
	on.polygon(PackedVector2Array([from, to, to + up, from + up]), Color.WHITE if is_left else SHADED, PackedVector2Array(
		[Vector2(part.position.x, part.end.y), part.end, Vector2(part.end.x, part.position.y), part.position]))


func _draw_crack(on: Mosaic, cell: Vector2i, tall: float) -> void:
	var middle := _corner(Vector2(cell) + Vector2(0.5, 0.5))
	var from := middle + Vector2.UP * tall
	var last := from + Vector2(-10, -6)
	for step: Vector2 in [Vector2(6, 5), Vector2(-3, 4), Vector2(8, 3), Vector2(2, 6), Vector2(-5, 7), Vector2(4, 8)] as Array[Vector2]:
		on.line(last, last + step, CRACK, 3)
		last += step
