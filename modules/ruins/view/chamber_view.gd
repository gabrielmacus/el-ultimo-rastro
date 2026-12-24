class_name ChamberView
extends Node2D
## La sala que se cierra, en pantalla: las dos paredes que avanzan y empujan, las palancas, la columna y el dibujo del piso.

const LOW := 10.0          # píxeles: la pared de adelante va cortada, para no tapar a nadie
const ENGRAVED: Shader = preload("res://modules/ruins/view/engraved.gdshader")
const MARK := 2.3          # metros que mide el dibujo del piso
const RAILS: Array[float] = [-3.5, 3.5]   # metros desde el medio de la pared
const RING := 1.5          # metros del medio al borde tallado que lo rodea
const PANEL := 3.0          # metros de cada tramo de pared con pinchos
const SPIKES := 40.0        # píxeles de la imagen que asoman a cada lado
const COLUMN_SINK := 6.0    # píxeles
const FALLS_IN := 0.45     # segundos que tarda en caer la columna
const LEANS := 1.1          # radianes: cuán parada está la columna cuando empieza a caer

var chamber: ChamberData
var origin: Vector2        # metros: la esquina de la ruina

var _blocks := Node2D.new()
var _lying := Node2D.new()
var _standing: StillSprite
var _slabs := Node2D.new()   # las puertas trabadas
var _shapes: Array[CollisionPolygon2D] = []
var _stones: Dictionary[MechanismData, SignStone] = {}
var _shown := -1.0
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
	_standing.visible = not column.is_used and _is_uncovered(column)
	for mechanism in _stones:
		_stones[mechanism].visible = _is_uncovered(mechanism)
		if _stones[mechanism].is_down != mechanism.is_used:
			_stones[mechanism].is_down = mechanism.is_used
	_slabs.visible = chamber.state == ChamberData.State.CLOSING
	if chamber.half != _shown:
		_follow()


func _is_uncovered(mechanism: MechanismData) -> bool:
	return absf(chamber.local(mechanism.position).x) + 0.1 < chamber.half


func _follow() -> void:
	_shown = chamber.half
	_blocks.queue_redraw()
	for i in 2:
		var area := _block(i * 2 - 1)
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


func _show_mark() -> void:
	var mark := Sprite2D.new()
	mark.texture = chamber.answer().meaning.picture
	# Acostado en el piso, con la parte de arriba para el fondo
	var pixel := MARK / maxf(mark.texture.get_width(), mark.texture.get_height())
	mark.transform = Transform2D(
		IsoProjection.to_screen(Vector2(1, -1) * pixel * sqrt(0.5)), IsoProjection.to_screen(Vector2(1, 1) * pixel * sqrt(0.5)),
		IsoProjection.to_screen(chamber.center))
	mark.material = ShaderMaterial.new()
	(mark.material as ShaderMaterial).shader = ENGRAVED
	mark.z_index = -3
	var ring := Node2D.new()
	ring.z_index = -3
	ring.position = mark.position
	ring.draw.connect(func() -> void:
		for wide: float in [RING, RING - 0.14]:
			ring.draw_polyline(_circle(wide), RuinView.CRACK, 2))
	add_child(ring)
	add_child(mark)


func _circle(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 33:
		points.append(IsoProjection.to_screen(Vector2.from_angle(TAU * i / 32) * radius))
	return points


func _show_mechanism(mechanism: MechanismData) -> void:
	var spot := IsoProjection.to_screen(mechanism.position)
	if mechanism.is_column():
		_standing = StoneWork.stand("push_column", COLUMN_SINK)
		_standing.name = "Column"
		_standing.position = spot
		add_child(_standing)
		TargetView.show_as(OfferMechanismsHandler.KIND, mechanism.id, _standing)
		return
	var stone := SignStone.new()
	stone.word = mechanism.word
	stone.has_lever = true
	stone.position = spot
	add_child(stone)
	_stones[mechanism] = stone
	TargetView.show_as(OfferMechanismsHandler.KIND, mechanism.id, stone)


# En la pared del fondo, la única que se ve de frente: la losa que cae, y a los lados los rieles
func _hang_doors() -> void:
	add_child(_slabs)
	for side: int in [-1, 1]:
		var out := chamber.along * side
		if out.dot(Vector2.ONE) > 0:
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
			StoneWork.hang(self, "teeth_wall", chamber.center + out * chamber.half_long + chamber.across * rail, is_left)


func _draw_blocks() -> void:
	for side: int in [-1, 1]:
		var area := _block(side)
		if area.size.x < 0.01 or area.size.y < 0.01:
			continue
		var out := chamber.across * side
		var is_behind := out.dot(Vector2.ONE) < 0
		var tall := RuinView.TALL if is_behind else LOW
		var ground := _corners(area)
		var on := Mosaic.new()
		on.polygon(PackedVector2Array([ground[3], ground[2], ground[2] + Vector2.UP * tall, ground[3] + Vector2.UP * tall]), RuinView.TOP)
		on.polygon(PackedVector2Array([ground[2], ground[1], ground[1] + Vector2.UP * tall, ground[2] + Vector2.UP * tall]), RuinView.TOP)
		var top := _corners(area, tall)
		on.polygon(top, RuinView.TOP.lightened(0.14))
		for i in 4:
			on.line(top[i], top[(i + 1) % 4], RuinView.RIM, 3)
		on.draw(_blocks)
		if is_behind:
			_draw_spikes(area, out.y < 0)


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
