class_name GatheringView
extends Node2D
## Ofrece lo que el jugador tiene al alcance. Mantener la tecla llena una barrita, y al completarse lo junta.

## Otro golpe mientras se junta: un hachazo, un tirón.
signal struck(type: ResourceSourceType)

## Cuántos minutos del juego se trabajan por segundo real: un árbol son dos segundos de barrita.
const MINUTES_PER_SECOND := 45.0
const MINUTES_PER_STROKE := 45.0   # a lo sumo: un árbol son dos golpes, con su peso
const FLOAT_HEIGHT := 40.0
const FLOAT_SECONDS := 0.9

## Quién junta.
@export var gatherer: PlayerView

var _nearby: SourceResult
var _worked := 0.0   # minutos hechos de lo que se está juntando
var _working_on := 0
var _needs_release := false

@onready var _prompt: Label = $Prompt
@onready var _bar: ProgressBar = $Bar


func _ready() -> void:
	EventBus.subscribe(ResourceGatheredEvent, _on_gathered)


func _exit_tree() -> void:
	EventBus.unsubscribe(ResourceGatheredEvent, _on_gathered)


func _physics_process(delta: float) -> void:
	_nearby = _find()
	_work(delta)
	_update_prompt()


# Soltar la tecla o alejarse cancela. Después de juntar hay que volver a apretarla: así nadie gasta el día sin querer
func _work(delta: float) -> void:
	if not Input.is_action_pressed("gather"):
		_needs_release = false
	var is_working := _nearby != null and _nearby.fits and _nearby.has_energy \
		and Input.is_action_pressed("gather") and not _needs_release
	if not is_working or _nearby.id != _working_on:
		_worked = 0
	if not is_working:
		gatherer.stop_working()
		return
	_working_on = _nearby.id
	var stroke := _nearby.type.minutes / ceilf(_nearby.type.minutes / MINUTES_PER_STROKE)
	var hit_at := gatherer.hit_at(_nearby.type.gesture)
	var strokes := ceili(_worked / stroke - hit_at)
	_worked += MINUTES_PER_SECOND * delta
	var toward := _nearby.position - IsoProjection.to_world(gatherer.global_position)
	gatherer.work(_nearby.type.gesture, toward, fmod(_worked / stroke, 1.0))
	if ceili(_worked / stroke - hit_at) > maxi(strokes, 0) and _worked < _nearby.type.minutes:
		struck.emit(_nearby.type)
		get_tree().call_group(GatherableView.ALL, &"shake", _nearby.id, signf(IsoProjection.to_screen(toward).x))
	if _worked >= _nearby.type.minutes:
		_worked = 0
		_needs_release = true
		gatherer.stop_working()
		GatheringModule.gather_resource.handle(gatherer.explorer_id, _nearby.id)
		_nearby = _find()


func _find() -> SourceResult:
	return GatheringModule.find_source.handle(
		gatherer.explorer_id, IsoProjection.to_world(gatherer.global_position))


func _update_prompt() -> void:
	_prompt.visible = _nearby != null
	_bar.visible = _worked > 0
	if _nearby == null:
		return
	_prompt.text = _offer(_nearby)
	var below := IsoProjection.to_screen(_nearby.position) + Vector2(0, 18)
	_center(_prompt, below)
	_bar.value = _worked / _nearby.type.minutes
	_bar.global_position = below + Vector2(-_bar.size.x / 2, 26)


func _offer(source: SourceResult) -> String:
	if not source.fits:
		return "No entra más: " + source.type.resource.display_name
	if not source.has_energy:
		return "Sin energía para " + source.type.verb.to_lower()
	return "[E] %s  (%s, -%d energía)" % [source.type.verb, GameTime.duration(source.type.minutes), source.energy_cost]


func _on_gathered(event: ResourceGatheredEvent) -> void:
	var label := Label.new()
	label.text = "+%d %s" % [event.amount, event.resource.display_name]
	label.label_settings = _prompt.label_settings
	label.material = _prompt.material
	add_child(label)
	_center(label, gatherer.global_position + Vector2(0, -75))
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - FLOAT_HEIGHT, FLOAT_SECONDS)
	tween.parallel().tween_property(label, "modulate:a", 0.0, FLOAT_SECONDS).set_ease(Tween.EASE_IN)
	tween.tween_callback(label.queue_free)


func _center(label: Label, at: Vector2) -> void:
	label.reset_size()
	label.global_position = at - Vector2(label.size.x / 2, 0)
