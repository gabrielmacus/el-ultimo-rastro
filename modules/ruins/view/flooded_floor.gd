class_name FloodedFloor
extends Node2D
## Agua quieta sobre el piso de una sala, con gotas que caen y se abren en círculos.

const WATER := Color(0.13, 0.27, 0.33, 0.62)
const SHINE := Color(0.62, 0.82, 0.86)
const EVERY := 0.08   # segundos entre un cuadro y otro
const LIVES := 2.2    # segundos que dura cada círculo
const WIDE := 0.9     # metros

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


func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([
		area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)].map(
			func(corner: Vector2) -> Vector2: return IsoProjection.to_screen(corner))), WATER)


func _draw_rings() -> void:
	for ring in _rings:
		if ring.z <= 0 or ring.z >= LIVES:
			continue
		var points := PackedVector2Array()
		for i in 25:
			points.append(IsoProjection.to_screen(Vector2(ring.x, ring.y) + Vector2.from_angle(TAU * i / 24) * WIDE * ring.z / LIVES))
		_drops.draw_polyline(points, Color(SHINE, 0.55 * (1 - ring.z / LIVES)), 1.5)
