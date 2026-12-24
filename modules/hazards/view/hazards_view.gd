class_name HazardsView
extends Node2D
## Los peligros del entorno en pantalla: los hace correr, los dibuja y avisa al explorador lo que le pasó.

const FEELS_FROM := 16.0   # metros: más lejos no se siente temblar el piso
const SHAKE := 5.0         # píxeles
const HIT_SHAKE := 9.0
const BARE := 0.6         # metros sin plantas alrededor de un pozo: las sacó quien lo cavó
const CALMS := 5.0         # qué tan rápido se le pasa
const RED := Color(1.6, 0.5, 0.4)

@export var explorer: PlayerView
@export var map: MapView
@export var notice: NewsNotice
## Los que pueden aparecer solos por el mapa. El orden es quién elige lugar primero.
@export var pits: Array[HazardType] = []
@export var rhythm: RhythmType

var _views: Dictionary[int, Node2D] = {}
var _is_new_map := false
var _shake := 0.0
var _camera: Camera2D


func _ready() -> void:
	_camera = explorer.get_node("Camera")
	EventBus.subscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.subscribe(HazardLaidEvent, _on_laid)
	EventBus.subscribe(RockSetOffEvent, _on_rock_set_off)
	EventBus.subscribe(RockStoppedEvent, _on_rock_stopped)
	EventBus.subscribe(ActorStruckEvent, _on_struck)


func _exit_tree() -> void:
	EventBus.unsubscribe(MapGeneratedEvent, _on_map_generated)
	EventBus.unsubscribe(HazardLaidEvent, _on_laid)
	EventBus.unsubscribe(RockSetOffEvent, _on_rock_set_off)
	EventBus.unsubscribe(RockStoppedEvent, _on_rock_stopped)
	EventBus.unsubscribe(ActorStruckEvent, _on_struck)


func _physics_process(delta: float) -> void:
	# Recién cuando todos recibieron el mapa se sabe de quién es la tierra
	if _is_new_map:
		_is_new_map = false
		var host := TribesModule.get_host.handle(null)
		HazardsModule.place_hazards.handle(pits, rhythm, &"" if host == null else host.fighter.side)
	HazardsModule.run_hazards.handle(delta)
	_shake = lerpf(_shake, 0, 1 - exp(-CALMS * delta))
	for view: Node2D in _views.values():
		if view is RollingRock:
			_shake = maxf(_shake, SHAKE * _closeness((view as RollingRock).hazard.position))
	_camera.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake) / 2)


# 1 al lado del explorador, 0 donde ya no se siente
func _closeness(place: Vector2) -> float:
	var far := ActorsModule.get_position.handle(explorer.explorer_id).distance_to(place)
	return clampf(1 - far / FEELS_FROM, 0, 1)


func _on_map_generated(_event: MapGeneratedEvent) -> void:
	for old in get_children():
		remove_child(old)
		old.queue_free()
	_views.clear()
	_shake = 0
	_is_new_map = true


func _on_laid(event: HazardLaidEvent) -> void:
	if event.hazard.type.sign_shown == HazardSign.Kind.CRACKS:
		var slab := LooseSlab.new()
		slab.hazard = event.hazard
		_show(event.hazard, slab)
		return
	var view := PitView.new()
	view.hazard = event.hazard
	view.ground = map.ground_material()
	_show(event.hazard, view)
	map.clear_plants(event.hazard.position, event.hazard.type.radius * PitView.WIDE + BARE)


func _on_rock_set_off(event: RockSetOffEvent) -> void:
	var view := RollingRock.new()
	view.hazard = event.hazard
	_show(event.hazard, view)


func _show(hazard: HazardData, view: Node2D) -> void:
	view.position = IsoProjection.to_screen(hazard.position)
	add_child(view)
	view.reset_physics_interpolation()
	_views[hazard.id] = view


func _on_rock_stopped(event: RockStoppedEvent) -> void:
	var rolled: RollingRock = _views[event.hazard_id]
	_views.erase(event.hazard_id)
	_shake = maxf(_shake, HIT_SHAKE * _closeness(event.position))
	rolled.shatter()


## Tiembla todo, por ejemplo porque algo se derrumbó.
func shake(pixels: float) -> void:
	_shake = maxf(_shake, pixels)


func _on_struck(event: ActorStruckEvent) -> void:
	if _views.get(event.hazard.id) is PitView:
		if event.held_for > 0:
			(_views[event.hazard.id] as PitView).open()
	if event.actor_id != explorer.explorer_id:
		return
	_shake = HIT_SHAKE
	explorer.modulate = RED
	explorer.create_tween().tween_property(explorer, "modulate", Color.WHITE, 0.5)
	notice.tell(event.hazard.type.told, "Acampá y vendate la pierna para curarte" if event.hazard.type.leaves_lame else "Se puede volver a bajar por ahí" if event.hazard.type.motive == Motive.Kind.BENEATH else "", Ink.RED)
