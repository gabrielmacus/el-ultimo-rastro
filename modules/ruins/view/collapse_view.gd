class_name CollapseView
extends Node2D
## La ruina que se cae: piedras detrás del explorador y, por las grietas del techo, luz de afuera que marca por dónde salir.

const SEEN_FROM := 13.0       # metros: más lejos no se ve caer
const STONES := 3             # una piedra cada tantas celdas
const SHAFT_EVERY := 6.5      # metros
const DAYLIGHT := Color(0.86, 0.95, 0.82)
const BEAM := 190.0           # píxeles de alto
const FALLS := 0.35           # segundos

var ruin: RuinData
var rubble: Array[Texture2D] = []
var explorer: Node2D

var _fallen: Dictionary[Vector2i, bool] = {}


func _ready() -> void:
	y_sort_enabled = true
	var ends := ruin.halls[RuinPlan.Hall.FAR].ends
	var left := SHAFT_EVERY / 2
	for i in range(1, ends.size()):
		var length := ends[i - 1].distance_to(ends[i])
		while left < length:
			_open_shaft(ends[i - 1].move_toward(ends[i], left))
			left += SHAFT_EVERY
		left -= length


func _physics_process(_delta: float) -> void:
	if ruin.collapse == null:
		queue_free()
		return
	var here := IsoProjection.to_world(explorer.global_position)
	for cell in ruin.collapse.steps:
		if _fallen.has(cell) or ruin.collapse.far(cell) <= ruin.collapse.limit:
			continue
		_fallen[cell] = true
		var spot := ruin.origin + Vector2(cell) + Vector2(0.5, 0.5)
		if hash(cell) % STONES == 0 and spot.distance_to(here) < SEEN_FROM:
			_drop(spot)


func _open_shaft(place: Vector2) -> void:
	var spot := IsoProjection.to_screen(place)
	add_child(RuinView.glow(spot, 1.1, DAYLIGHT, 1.0))
	var beam := Polygon2D.new()
	beam.polygon = PackedVector2Array([Vector2(-12, -BEAM), Vector2(12, -BEAM), Vector2(38, 0), Vector2(0, 14), Vector2(-38, 0)])
	beam.vertex_colors = PackedColorArray([
		Color(DAYLIGHT, 0.32), Color(DAYLIGHT, 0.32), Color(DAYLIGHT, 0.06), Color(DAYLIGHT, 0.04), Color(DAYLIGHT, 0.06)])
	beam.position = spot
	add_child(beam)


func _drop(place: Vector2) -> void:
	var stone := StillSprite.new()
	stone.pictures = rubble
	stone.look = hash(place) % rubble.size()
	stone.has_shadow = false
	stone.material = StoneWork.plain()
	stone.position = IsoProjection.to_screen(place)
	add_child(stone)
	stone.position.y -= 150
	stone.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN) \
		.tween_property(stone, "position:y", stone.position.y + 150, FALLS)
