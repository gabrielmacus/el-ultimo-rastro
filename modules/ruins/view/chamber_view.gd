class_name ChamberView
extends Node2D
## La sala que se cierra, en pantalla: las dos paredes que avanzan y empujan, las palancas, la columna y el dibujo del piso.

const LOW := 10.0          # píxeles: la pared de adelante va cortada, para no tapar a nadie
const ENGRAVED: Shader = preload("res://modules/ruins/view/engraved.gdshader")
const MARK := 2.3          # metros que mide el dibujo del piso
const RING := 1.5          # metros del medio al borde tallado que lo rodea
const COURSES := 3
const TEETH := 1.0         # metros entre tallas de la pared
const STONE := Color("9a8c75")
const FALLS_IN := 0.45     # segundos que tarda en caer la columna
const COLUMN_THICK := 24.0   # píxeles

var chamber: ChamberData
var column_picture: Texture2D

var _blocks := Node2D.new()
var _lying := Node2D.new()
var _standing := StillSprite.new()
var _shapes: Array[CollisionPolygon2D] = []
var _stones: Dictionary[MechanismData, SignStone] = {}
var _shown := -1.0
var _fall := 0.0   # de 0 a 1: cuánto cayó la columna


func _ready() -> void:
	y_sort_enabled = true
	_show_mark()
	_blocks.z_index = -2
	_blocks.draw.connect(_draw_blocks)
	add_child(_blocks)
	_lying.z_index = -1
	_lying.draw.connect(_draw_lying)
	add_child(_lying)
	for side in 2:
		var body := StaticBody2D.new()
		var shape := CollisionPolygon2D.new()
		body.add_child(shape)
		add_child(body)
		_shapes.append(shape)
	for mechanism in chamber.mechanisms:
		_show_mechanism(mechanism)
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
		_standing.name = "Column"
		_standing.pictures = [column_picture]
		_standing.has_shadow = false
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


func _draw_blocks() -> void:
	var on := Mosaic.new()
	for side: int in [-1, 1]:
		var area := _block(side)
		if area.size.x < 0.01 or area.size.y < 0.01:
			continue
		var is_behind := (chamber.across * side).dot(Vector2.ONE) < 0
		var tall := RuinView.TALL if is_behind else LOW
		var ground := _corners(area)
		_draw_face(on, ground[3], ground[2], tall, RuinView.FACE_LEFT, area.size.x)
		_draw_face(on, ground[2], ground[1], tall, RuinView.FACE_RIGHT, area.size.y)
		var top := _corners(area, tall)
		on.polygon(top, RuinView.TOP.lightened(0.14))
		for i in 4:
			on.line(top[i], top[(i + 1) % 4], RuinView.RIM, 3)
	on.draw(_blocks)


# Con dientes tallados: se nota que no es una pared cualquiera
func _draw_face(on: Mosaic, from: Vector2, to: Vector2, tall: float, color: Color, metres: float) -> void:
	var up := Vector2.UP * tall
	on.polygon(PackedVector2Array([from, to, to + up, from + up]), color.lightened(0.08))
	if tall <= LOW:
		return
	for i in range(1, COURSES):
		on.line(from + up * i / COURSES, to + up * i / COURSES, RuinView.FACE_SEAM, 2)
	var teeth := floori(metres / TEETH)
	for i in teeth:
		var middle := from.lerp(to, (i + 0.5) / teeth) + up * 0.5
		var half := (to - from) / teeth * 0.36
		on.polygon(PackedVector2Array([middle - half, middle + up * 0.17, middle + half, middle - up * 0.17]), STONE)
		on.polygon(PackedVector2Array([middle - half * 0.5, middle + up * 0.08, middle + half * 0.5, middle - up * 0.08]), RuinView.CRACK)


func _draw_lying() -> void:
	if _fall <= 0:
		return
	# Primero se inclina; en el piso cruza la sala de lado a lado
	var reach := chamber.across * MechanismData.COLUMN_REACH
	var foot := IsoProjection.to_screen(chamber.center - reach) + Vector2.UP * COLUMN_THICK / 2
	var end := IsoProjection.to_screen(chamber.center + reach) + Vector2.UP * COLUMN_THICK / 2
	var high := foot + Vector2.UP * foot.distance_to(end) * 0.6
	var tip := high.lerp(end, _fall * _fall)
	var on := Mosaic.new()
	var side := (tip - foot).orthogonal().normalized()
	on.line(foot, tip, RuinView.CRACK, COLUMN_THICK + 4)
	for i in 5:
		var shift := side * COLUMN_THICK * (i - 2) / 5.0
		on.line(foot + shift, tip + shift, STONE.darkened(0.12 * absf(i - 1.0)), COLUMN_THICK / 5 - 1)
	for part: float in [0.33, 0.68]:
		var joint := foot.lerp(tip, part)
		on.line(joint - side * COLUMN_THICK / 2, joint + side * COLUMN_THICK / 2, RuinView.CRACK, 2)
	on.draw(_lying)
