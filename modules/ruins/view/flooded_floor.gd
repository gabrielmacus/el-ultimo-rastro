class_name FloodedFloor
extends Node2D
## Las gotas que caen en el agua de una sala y se abren en círculos.

const DROP := "water_drop"   # una fila, de recién caída a casi borrada
const FRAMES := 4
const EVERY := 0.08   # segundos entre un cuadro y otro
const LIVES := 1.2    # segundos que dura cada círculo
const WIDE := 0.6     # metros

var area: Rect2       # metros

var _rings: Array[Vector3] = []   # dónde, y qué edad tiene
var _drops := Node2D.new()
var _next := 0.0


func _ready() -> void:
	z_index = -3
	for i in 4:
		_rings.append(Vector3(0, 0, LIVES + i * 0.5))
	_drops.draw.connect(_draw_rings)
	add_child(_drops)


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0:
		return
	_next = EVERY
	for i in _rings.size():
		_rings[i].z += EVERY
		if _rings[i].z >= LIVES:
			var spot := area.grow(-WIDE).position + Vector2(randf(), randf()) * area.grow(-WIDE).size
			_rings[i] = Vector3(spot.x, spot.y, randf_range(-1.5, 0))
	_drops.queue_redraw()


func _draw_rings() -> void:
	for ring in _rings:
		if ring.z <= 0 or ring.z >= LIVES:
			continue
		var picture := StoneWork.picture(DROP)
		var one := Vector2(picture.get_width() / float(FRAMES), picture.get_height())
		var size := one * StoneWork.SIZE
		_drops.draw_texture_rect_region(picture, Rect2(IsoProjection.to_screen(Vector2(ring.x, ring.y)) - size / 2, size),
			Rect2(Vector2(one.x * floorf(ring.z / LIVES * FRAMES), 0), one))
