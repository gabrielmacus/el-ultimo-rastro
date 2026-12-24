class_name GatheringView
extends Node2D
## Juntar lo que se eligió: mantener la tecla llena una barrita, y al completarse lo junta.

## Otro golpe mientras se junta: un hachazo, un tirón.
signal struck(type: ResourceSourceType)

## Cuántos minutos del juego se trabajan por segundo real: un árbol son dos segundos de barrita.
const MINUTES_PER_SECOND := 45.0
const MINUTES_PER_STROKE := 45.0   # a lo sumo: un árbol son dos golpes, con su peso
const SHORTEST := 0.7   # segundos: lo que se junta enseguida igual necesita su gesto
const FLOAT_HEIGHT := 40.0
const FLOAT_SECONDS := 0.9
const PICTURE_SIDE := 22.0
const HANDS := Vector2(0, -26)
const BACKPACK := Vector2(0, -38)

## Quién junta.
@export var gatherer: PlayerView
@export var targets: TargetView

var _worked := 0.0   # minutos hechos de lo que se está juntando
var _working_on := 0   # 0 = nada
var _place: Vector2
var _minutes := 1.0

@onready var _bar: ProgressBar = $Bar


func _ready() -> void:
	targets.describe(OfferSourcesHandler.KIND, _describe)
	EventBus.subscribe(TargetUsedEvent, _on_used)
	EventBus.subscribe(TargetReleasedEvent, _on_released)
	EventBus.subscribe(ResourceGatheredEvent, _on_gathered)


func _exit_tree() -> void:
	EventBus.unsubscribe(TargetUsedEvent, _on_used)
	EventBus.unsubscribe(TargetReleasedEvent, _on_released)
	EventBus.unsubscribe(ResourceGatheredEvent, _on_gathered)


func _physics_process(delta: float) -> void:
	_work(delta)
	_show_progress()


# Soltar la tecla o alejarse cancela. Después de juntar hay que volver a apretarla: así nadie gasta el día sin querer
func _work(delta: float) -> void:
	var source := GatheringModule.check_source.handle(gatherer.explorer_id, _working_on) if _is_still_there() else null
	if source == null or not source.fits or not source.has_energy:
		_stop()
		return
	_place = source.position
	_minutes = source.type.minutes
	var stroke := _minutes / ceilf(_minutes / MINUTES_PER_STROKE)
	var hit_at := gatherer.hit_at(source.type.gesture)
	var strokes := ceili(_worked / stroke - hit_at)
	_worked += minf(MINUTES_PER_SECOND, _minutes / SHORTEST) * delta
	var toward := _place - IsoProjection.to_world(gatherer.global_position)
	gatherer.work(source.type.gesture, toward, fmod(_worked / stroke, 1.0))
	if ceili(_worked / stroke - hit_at) > maxi(strokes, 0) and _worked < _minutes:
		struck.emit(source.type)
		get_tree().call_group(GatherableView.ALL, &"shake", source.id, signf(IsoProjection.to_screen(toward).x))
	if _worked >= _minutes:
		_stop()
		GatheringModule.gather_resource.handle(gatherer.explorer_id, source.id)


# Lo que se trabaja es lo elegido al apretar la tecla: si se aleja, deja de estar elegido
func _is_still_there() -> bool:
	return _working_on != 0 and targets.target != null \
		and targets.target.kind == OfferSourcesHandler.KIND and targets.target.id == _working_on


func _stop() -> void:
	if _working_on != 0:
		gatherer.stop_working()
	_working_on = 0
	_worked = 0


func _show_progress() -> void:
	_bar.visible = _worked > 0
	if not _bar.visible:
		return
	_bar.value = _worked / _minutes
	_bar.global_position = IsoProjection.to_screen(_place) + Vector2(-_bar.size.x / 2, 44)


func _describe(source_id: int) -> TargetText:
	var source := GatheringModule.check_source.handle(gatherer.explorer_id, source_id)
	if source == null:
		return null
	if not source.fits:
		return TargetText.new("No entra más: " + source.type.resource.display_name, false)
	if not source.has_energy:
		return TargetText.new("Sin energía para " + source.type.verb.to_lower(), false)
	return TargetText.new("%s  (%s, -%d energía)" % [source.type.verb, GameTime.duration(source.type.minutes), source.energy_cost])


func _on_used(event: TargetUsedEvent) -> void:
	if event.target.kind == OfferSourcesHandler.KIND:
		_working_on = event.target.id


func _on_released(_event: TargetReleasedEvent) -> void:
	_stop()


func _on_gathered(event: ResourceGatheredEvent) -> void:
	_put_away(event.resource)
	var label := Ink.write("+%d %s" % [event.amount, event.resource.display_name], &"Sign")
	label.material = _bar.material
	add_child(label)
	_center(label, gatherer.global_position + Vector2(0, -75))
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - FLOAT_HEIGHT, FLOAT_SECONDS)
	tween.parallel().tween_property(label, "modulate:a", 0.0, FLOAT_SECONDS).set_ease(Tween.EASE_IN)
	tween.tween_callback(label.queue_free)


# Se lo ve un instante en la mano y va a la mochila
func _put_away(resource: ResourceType) -> void:
	if resource.picture == null:
		return
	var item := Sprite2D.new()
	item.texture = resource.picture
	item.scale = Vector2.ONE * PICTURE_SIDE / resource.picture.get_height()
	item.z_index = 1
	gatherer.add_child(item)
	item.offset = gatherer.floor_lift() / item.scale
	item.position = HANDS
	var tween := item.create_tween()
	tween.tween_property(item, "position", HANDS + Vector2(0, -8), 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(0.25)
	tween.tween_property(item, "position", BACKPACK, 0.2).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(item, "scale", Vector2.ZERO, 0.2).set_ease(Tween.EASE_IN)
	tween.tween_callback(item.queue_free)


func _center(label: Label, at: Vector2) -> void:
	label.reset_size()
	label.global_position = at - Vector2(label.size.x / 2, 0)
