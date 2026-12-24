class_name ChamberView
extends Node2D
## La sala que se cierra, en pantalla: las dos paredes que avanzan y empujan, las palancas, la columna y el dibujo del piso.

const LOW := 10.0          # píxeles: la pared de adelante va cortada, para no tapar a nadie
const RAILS: Array[float] = [-3.5, 3.5]   # metros desde el medio de la pared
const PANEL := 3.0          # metros de cada tramo de pared con pinchos
const SPIKES := 40.0        # píxeles de la imagen que asoman a cada lado
const COLUMN_SINK := 6.0    # píxeles
const COLUMN_BASE := 0.3    # metros
const FALLS_IN := 0.45     # segundos que tarda en caer la columna
const RATTLES := 1.6        # píxeles que tiemblan las paredes antes de moverse, y la columna con cada avance
const LURCHES := 5.0        # y de un golpe
const LEANS := 1.1          # radianes: cuán parada está la columna cuando empieza a caer

var chamber: ChamberData
var origin: Vector2        # metros: la esquina de la ruina
var is_tall: Callable      # si en una pared se puede colgar algo

var _blocks := Node2D.new()
var _lying := Node2D.new()
var _standing: StillSprite
var _slabs := Node2D.new()   # las puertas trabadas
var _low_slab := Rect2()     # la de adelante: qué ocupa, en metros
var _shapes: Array[CollisionPolygon2D] = []
var _stones: Dictionary[MechanismData, SignStone] = {}
var _shown := -1.0
var _lights: Array[PointLight2D] = []   # lo que se mueve se tiene que ver
var _fall := 0.0   # de 0 a 1: cuánto cayó la columna


func _ready() -> void:
	y_sort_enabled = true
	_show_mark()
	_blocks.z_index = -2
	_blocks.draw.connect(_draw_blocks)
	_blocks.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_blocks)
	_lying.z_index = -1
	_lying.draw.connect(_draw_lying)
	_lying.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_lying)
	for side in 2:
		var body := StaticBody2D.new()
		var shape := CollisionPolygon2D.new()
		body.add_child(shape)
		add_child(body)
		_shapes.append(shape)
		_lights.append(RuinView.glow(Vector2.ZERO, 1.5, TorchView.LIT, 0.9))
		add_child(_lights[side])
	for mechanism in chamber.mechanisms:
		_show_mechanism(mechanism)
	_hang_doors()
	_follow()


func _physics_process(delta: float) -> void:
	var column := chamber.column()
	var before := _fall
	_fall = move_toward(_fall, 1.0, delta / FALLS_IN) if column.is_used else 0.0
	if _fall != before:
		_lying.queue_redraw()
	_show(_standing, not column.is_used and _is_uncovered(column))
	for mechanism in _stones:
		_show(_stones[mechanism], _is_uncovered(mechanism))
		if _stones[mechanism].is_down != mechanism.is_used:
			_stones[mechanism].is_down = mechanism.is_used
	if _slabs.visible != (chamber.state == ChamberData.State.CLOSING):
		_slabs.visible = not _slabs.visible
		_blocks.queue_redraw()
	for light in _lights:
		light.visible = _slabs.visible
	if chamber.half != _shown:
		_follow()
	_rattle()


# Antes de moverse tiemblan; con un golpe, más. La columna se sacude con cada avance: está floja
func _rattle() -> void:
	var is_closing := chamber.state == ChamberData.State.CLOSING
	var wall := LURCHES if chamber.lurch > 0 else RATTLES if is_closing and chamber.waits > 0 else 0.0
	_blocks.position.x = randf_range(-wall, wall)
	var loose := maxf(wall, RATTLES * chamber.hurry * 0.6) if is_closing and not chamber.column().is_used else 0.0
	_standing.position.x = IsoProjection.to_screen(chamber.column().position).x + randf_range(-loose, loose)


# Lo que no se ve tampoco se choca
func _show(thing: Node2D, is_seen: bool) -> void:
	if thing.visible != is_seen:
		thing.visible = is_seen
		(thing.get_node("Body/Base") as CollisionPolygon2D).set_deferred(&"disabled", not is_seen)


func _is_uncovered(mechanism: MechanismData) -> bool:
	return absf(chamber.local(mechanism.position).x) + 0.1 < chamber.half


func _follow() -> void:
	_shown = chamber.half
	_blocks.queue_redraw()
	for i in 2:
		var area := _block(i * 2 - 1)
		_lights[i].position = IsoProjection.to_screen(chamber.center + chamber.across * (i * 2 - 1) * (chamber.half - 0.6)) + Vector2.UP * 20
		_shapes[i].disabled = area.size.x < 0.01 or area.size.y < 0.01
		if not _shapes[i].disabled:
			_shapes[i].polygon = _corners(area)


# Lo que ya ocupa la pared de un lado, en metros
func _block(side: int) -> Rect2:
	var from := chamber.center + chamber.across * side * chamber.half - chamber.along * chamber.half_long
	var to := chamber.center + chamber.across * side * chamber.half_wide + chamber.along * chamber.half_long
	return Rect2(from, Vector2.ZERO).expand(to)


func _corners(area: Rect2, up := 0.0) -> PackedVector2Array:
	return PackedVector2Array([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)].map(
		func(corner: Vector2) -> Vector2: return IsoProjection.to_screen(corner) + Vector2.UP * up))


# Lo que nombra la palanca que corresponde, tallado en el piso
func _show_mark() -> void:
	for name_of: String in ["floor_ring", "floor_sign_" + chamber.answer().meaning.id]:
		StoneWork.lay(self, name_of, chamber.center).z_index = -3


func _show_mechanism(mechanism: MechanismData) -> void:
	if mechanism.is_column():
		_standing = StoneWork.stand("push_column", COLUMN_SINK)
		_standing.name = "Column"
		add_child(StoneWork.solid(_standing, mechanism.position, IsoProjection.circle_to_screen(COLUMN_BASE)))
		TargetView.show_as(OfferMechanismsHandler.KIND, mechanism.id, _standing)
		return
	var stone := SignStone.new()
	stone.word = mechanism.word
	stone.has_lever = true
	add_child(StoneWork.solid(stone, mechanism.position, StoneWork.slab_base(SignStone.LEVER_HALF)))
	_stones[mechanism] = stone
	TargetView.show_as(OfferMechanismsHandler.KIND, mechanism.id, stone)


# En la pared del fondo, la única que se ve de frente: la losa que cae, y a los lados los rieles. En la de adelante, su borde de arriba
func _hang_doors() -> void:
	add_child(_slabs)
	_slabs.z_index = -2
	_slabs.draw.connect(func() -> void:
		var on := Mosaic.new()
		on.blank = StoneWork.blank()
		_block_up(on, _low_slab, LOW)
		on.draw(_slabs, StoneWork.walls()))
	for side: int in [-1, 1]:
		var out := chamber.along * side
		if out.dot(Vector2.ONE) > 0:
			for cell in chamber.doors:
				if (origin + Vector2(cell) + Vector2(0.5, 0.5) - chamber.center).dot(out) > 0:
					var one := Rect2(origin + Vector2(cell), Vector2.ONE)
					_low_slab = _low_slab.merge(one) if _low_slab.has_area() else one
			continue
		var is_left := out.y < 0
		var middle := Vector2.ZERO
		var count := 0
		for cell in chamber.doors:
			var place := origin + Vector2(cell) + Vector2(0.5, 0.5)
			if (place - chamber.center).dot(out) > 0:
				middle += place
				count += 1
		StoneWork.hang(_slabs, "door_slab", middle / count - out * 0.5, is_left)
		for rail: float in RAILS:
			var foot := chamber.center + out * chamber.half_long + chamber.across * rail
			if is_tall.call(foot, is_left):
				StoneWork.hang(self, "teeth_wall", foot, is_left)


func _draw_blocks() -> void:
	for side: int in [-1, 1]:
		var area := _block(side)
		var out := chamber.across * side
		var is_behind := out.dot(Vector2.ONE) < 0
		if area.size.x < 0.01 or area.size.y < 0.01:
			if is_behind and chamber.state == ChamberData.State.CLOSING:   # los pinchos salen antes de que se mueva
				_draw_spikes(area, out.y < 0)
			continue
		var on := Mosaic.new()
		on.blank = StoneWork.blank()
		_block_up(on, area, RuinView.TALL if is_behind else LOW)
		on.draw(_blocks, StoneWork.walls())
		if is_behind:
			_draw_spikes(area, out.y < 0)


# Un bloque de piedra, metro por metro: las dos caras que se ven, y lo de arriba
func _block_up(on: Mosaic, area: Rect2, tall: float) -> void:
	for along in ceili(area.size.x):
		var wide := minf(1, area.size.x - along)
		var from := Vector2(area.position.x + along, area.end.y)
		RuinView.draw_face(on, IsoProjection.to_screen(from), IsoProjection.to_screen(from + Vector2(wide, 0)), tall, true, along, wide)
	for along in ceili(area.size.y):
		var wide := minf(1, area.size.y - along)
		var from := Vector2(area.end.x, area.end.y - along)
		RuinView.draw_face(on, IsoProjection.to_screen(from), IsoProjection.to_screen(from - Vector2(0, wide)), tall, false, along, wide)
	for x in ceili(area.size.x):
		for y in ceili(area.size.y):
			var part := Rect2(area.position + Vector2(x, y), (area.size - Vector2(x, y)).min(Vector2.ONE))
			on.polygon(_corners(part, tall), RuinView.TOP, RuinView.in_corners(StoneWork.top_part(Vector2i(x, y), part.size)))
	var top := _corners(area, tall)
	for i in 4:
		on.line(top[i], top[(i + 1) % 4], RuinView.RIM, 2)


# La cara que avanza, de a tramos
func _draw_spikes(area: Rect2, is_left: bool) -> void:
	var picture := StoneWork.picture("spike_wall_left" if is_left else "spike_wall_right")
	var from := Vector2(area.position.x, area.end.y) if is_left else area.end
	var along := Vector2.RIGHT if is_left else Vector2.UP
	# El borde de arriba de cada tramo empieza a la izquierda; el que sube arranca más abajo
	var corner := Vector2(SPIKES, 0.0 if is_left else StoneWork.LONG / 2.0) * StoneWork.SIZE
	for i in roundi(chamber.half_long * 2 / PANEL):
		var foot := IsoProjection.to_screen(from + along * PANEL * i)
		_blocks.draw_texture_rect(picture, Rect2(foot + Vector2.UP * StoneWork.HIGH * StoneWork.SIZE - corner, picture.get_size() * StoneWork.SIZE), false)


# Primero se inclina; en el piso cruza la sala de lado a lado
func _draw_lying() -> void:
	if _fall <= 0:
		return
	var is_left := absf(chamber.across.x) > 0.5
	var picture := StoneWork.picture("lying_column_left" if is_left else "lying_column_right")
	var reach := IsoProjection.to_screen(chamber.across.abs() * MechanismData.COLUMN_REACH)
	var size := picture.get_size() * reach.length() * 2 / Vector2(picture.get_width(), picture.get_width() / 2.0).length()
	var foot := IsoProjection.to_screen(chamber.center) - reach
	_lying.draw_set_transform(foot, -LEANS * (1 - _fall * _fall))
	_lying.draw_texture_rect(picture, Rect2(reach - size / 2 + Vector2.UP * size.y * 0.06, size), false)
	_lying.draw_set_transform(Vector2.ZERO)
