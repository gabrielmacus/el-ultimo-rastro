class_name RootTrailView
extends Node2D
## Las raíces de la planta por el piso, desde donde se empieza hasta la raíz madre. Cuanto más cerca, más gruesas, y la
## savia corre siempre hacia allá.

const SAP := Color("b6ff7a")
const THIN := 9.0          # píxeles
const THICK := 17.0
const WAVE := 5.0          # cuánto serpentean
const BRANCH_EVERY := 7    # puntos
const PULSE_GAP := 16      # puntos entre una gota de savia y la siguiente
const PULSE_SPEED := 7.0   # puntos por segundo

## A qué lugar llevan.
@export var target: ThingKind
## La raicita que sale a los costados.
@export var branch: Texture2D

var _points := PackedVector2Array()
var _time := 0.0

@onready var _root: Line2D = $Root
@onready var _shade: Line2D = $Shade
@onready var _branches: Node2D = $Branches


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
	_root.points = _points
	_shade.points = _points
	_grow_branches()


func _grow_branches() -> void:
	for old in _branches.get_children():
		old.queue_free()
	for i in range(BRANCH_EVERY, _points.size(), BRANCH_EVERY):
		var view := Sprite2D.new()
		view.texture = branch
		view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		view.position = _points[i]
		view.scale = Vector2(-1 if i % (BRANCH_EVERY * 2) == 0 else 1, 1) * StillSprite.SIZE
		_branches.add_child(view)


func _draw() -> void:
	var first := fmod(_time * PULSE_SPEED, PULSE_GAP)
	for i in ceili(_points.size() / float(PULSE_GAP)):
		var place := first + i * PULSE_GAP
		var index := floori(place)
		if index + 1 < _points.size():
			var at := _points[index].lerp(_points[index + 1], place - index)
			draw_circle(at, _width_at(index) / 2 + 3, Color(SAP, 0.25))
			draw_circle(at, _width_at(index) / 4, SAP)


func _width_at(index: int) -> float:
	return lerpf(THIN, THICK, float(index) / _points.size())
