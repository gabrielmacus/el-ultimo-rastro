class_name RootTrailView
extends Node2D
## Las raíces de la planta por el piso, desde donde se empieza hasta la raíz madre. Cuanto más cerca, más gruesas, y la
## savia corre siempre hacia allá.

const ROOT := Color("3f7d35")
const SAP := Color("b6ff7a")
const THIN := 3.0
const THICK := 13.0
const WAVE := 5.0          # cuánto serpentean
const BRANCH_EVERY := 5    # puntos
const PULSE_GAP := 16      # puntos entre una gota de savia y la siguiente
const PULSE_SPEED := 7.0   # puntos por segundo

## A qué lugar llevan.
@export var target: ThingKind

var _points := PackedVector2Array()
var _time := 0.0


# Va después del mapa: cuando le toca, las cosas ya están puestas y se las puede rodear
func _ready() -> void:
	EventBus.subscribe(MapGeneratedEvent, _on_map_generated)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_map_generated)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _on_map_generated(event: MapGeneratedEvent) -> void:
	_points.clear()
	for thing in event.map.things:
		if thing.kind == target:
			var way := WorldModule.trace_way.handle(event.map.start, thing.position)
			for i in way.size():
				var wave := Vector2(sin(i * 0.9), cos(i * 0.6)) * WAVE
				_points.append(IsoProjection.to_screen(way[i]) + wave)


func _draw() -> void:
	for i in range(1, _points.size()):
		var width := _width_at(i)
		draw_line(_points[i - 1], _points[i], ROOT.darkened(0.45), width + 4)
		draw_circle(_points[i], width / 2 + 2, ROOT.darkened(0.45))
	for i in range(1, _points.size()):
		var width := _width_at(i)
		draw_line(_points[i - 1], _points[i], ROOT, width)
		draw_circle(_points[i], width / 2, ROOT)
		if i % BRANCH_EVERY == 0:
			var side := 1.0 if i % (BRANCH_EVERY * 2) == 0 else -1.0
			var out := (_points[i] - _points[i - 1]).normalized().orthogonal() * side
			draw_line(_points[i], _points[i] + out * (10 + width) + Vector2(0, 5), ROOT, maxf(2, width / 3))
	var first := fmod(_time * PULSE_SPEED, PULSE_GAP)
	for i in ceili(_points.size() / float(PULSE_GAP)):
		var place := first + i * PULSE_GAP
		var index := floori(place)
		if index + 1 < _points.size():
			var at := _points[index].lerp(_points[index + 1], place - index)
			draw_circle(at, _width_at(index) / 2 + 5, Color(SAP, 0.3))
			draw_circle(at, _width_at(index) / 2 + 1, SAP)


func _width_at(index: int) -> float:
	return lerpf(THIN, THICK, float(index) / _points.size())
