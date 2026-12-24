class_name RootTangle
extends Node2D
## Raíces que entran por las paredes de una sala y laten despacio.

const DARK := Color("20301a")
const BARK := Color("4b6233")
const SAP := Color("a9d96b")
const BEAT := 2.6      # segundos

var room: Rect2        # metros
var from := PackedVector2Array()   # de qué lugares de la pared salen

var _sap := Node2D.new()
var _ways: Array[PackedVector2Array] = []
var _time := 0.0


func _ready() -> void:
	z_index = -2
	for i in from.size():
		_ways.append(_way(from[i], i))
	_sap.draw.connect(func() -> void:
		for way in _ways:
			_sap.draw_polyline(way, SAP, 2))
	add_child(_sap)


func _process(delta: float) -> void:
	_time += delta
	_sap.modulate.a = 0.25 + 0.6 * pow(maxf(0, sin(_time * TAU / BEAT)), 3)


func _draw() -> void:
	for way in _ways:
		draw_polyline(way, DARK, 13)
		draw_polyline(way, BARK, 8)
		for i in range(2, way.size() - 1, 2):
			var twig := (way[i + 1] - way[i]).orthogonal() * (0.7 if i % 4 == 0 else -0.7)
			draw_line(way[i], way[i] + twig, DARK, 6)
			draw_line(way[i], way[i] + twig, BARK, 3)


# Serpentea hacia el medio de la sala, siempre igual para el mismo lugar
func _way(start: Vector2, index: int) -> PackedVector2Array:
	var random := RandomNumberGenerator.new()
	random.seed = hash([start, index])
	var way := PackedVector2Array()
	var place := start
	var angle := start.angle_to_point(room.get_center()) + random.randf_range(-0.5, 0.5)
	for i in 9:
		way.append(IsoProjection.to_screen(place.clamp(room.position, room.end)))
		angle += random.randf_range(-0.55, 0.55)
		place += Vector2.from_angle(angle) * 0.42
	return way
