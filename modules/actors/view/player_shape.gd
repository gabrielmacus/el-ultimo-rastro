class_name PlayerShape
extends Node2D
## Dibujo provisorio del jugador: una cápsula con una marca que indica hacia dónde mira. Para poner un sprite se
## reemplaza este nodo por otro que escuche los mismos eventos.

const BODY := Color("5ec8e5")
const OUTLINE := Color("1d5a6e")
const MARK := Color("fff3b0")
const ROOT := Color("3f8a30")
const SAP := Color("b6ff7a")
const HEIGHT := 50.0
const HALF_WIDTH := 11.0

var actor_id: int

var _facing := Vector2i(1, 1)
var _is_walking := false
var _walked := 0.0
var _infection := 0


func _ready() -> void:
	EventBus.subscribe(ActorTurnedEvent, _on_turned)
	EventBus.subscribe(ActorStartedWalkingEvent, _on_started_walking)
	EventBus.subscribe(ActorStoppedWalkingEvent, _on_stopped_walking)
	EventBus.subscribe(InfectionSpreadEvent, _on_infection_spread)
	EventBus.subscribe(InfectionRecededEvent, _on_infection_receded)


func _exit_tree() -> void:
	EventBus.unsubscribe(ActorTurnedEvent, _on_turned)
	EventBus.unsubscribe(ActorStartedWalkingEvent, _on_started_walking)
	EventBus.unsubscribe(ActorStoppedWalkingEvent, _on_stopped_walking)
	EventBus.unsubscribe(InfectionSpreadEvent, _on_infection_spread)
	EventBus.unsubscribe(InfectionRecededEvent, _on_infection_receded)


func _process(delta: float) -> void:
	if _is_walking:
		_walked += delta
		queue_redraw()


func _draw() -> void:
	draw_colored_polygon(IsoProjection.circle_to_screen(0.35), Color(0, 0, 0, 0.3))
	# La marca va en el piso, adelante de los pies
	var ahead := Vector2(_facing).normalized()
	var side := ahead.orthogonal() * 0.18
	draw_colored_polygon(PackedVector2Array([
		IsoProjection.to_screen(ahead * 0.85),
		IsoProjection.to_screen(ahead * 0.5 + side),
		IsoProjection.to_screen(ahead * 0.5 - side),
	]), MARK)

	var step := absf(sin(_walked * 10)) * 3 if _is_walking else 0.0
	_draw_capsule(Vector2(0, -step), HALF_WIDTH + 2, OUTLINE)
	_draw_capsule(Vector2(0, -step), HALF_WIDTH, BODY)
	_draw_roots(Vector2(0, -step))


# Suben desde la mano: con cada nivel, un tramo más
func _draw_roots(feet: Vector2) -> void:
	var points: Array[Vector2] = [
		Vector2(10, -16), Vector2(3, -22), Vector2(9, -28), Vector2(0, -33), Vector2(6, -39), Vector2(-3, -44)]
	for i in _infection:
		draw_line(feet + points[i], feet + points[i + 1], ROOT, 4)
		draw_circle(feet + points[i + 1], 3, ROOT)
	if _infection == points.size() - 1:
		draw_circle(feet + Vector2(4, -41), 3.5, SAP)


func _draw_capsule(feet: Vector2, half_width: float, color: Color) -> void:
	var low := feet + Vector2(0, -HALF_WIDTH)
	var high := feet + Vector2(0, -HEIGHT + HALF_WIDTH)
	draw_circle(low, half_width, color)
	draw_circle(high, half_width, color)
	draw_rect(Rect2(high.x - half_width, high.y, half_width * 2, low.y - high.y), color)


func _on_turned(event: ActorTurnedEvent) -> void:
	if event.actor_id != actor_id:
		return
	_facing = event.facing
	queue_redraw()


func _on_started_walking(event: ActorStartedWalkingEvent) -> void:
	if event.actor_id == actor_id:
		_is_walking = true


func _on_infection_spread(event: InfectionSpreadEvent) -> void:
	if event.explorer_id == actor_id:
		_infection = event.level
		queue_redraw()


func _on_infection_receded(event: InfectionRecededEvent) -> void:
	if event.explorer_id == actor_id:
		_infection = event.level
		queue_redraw()


func _on_stopped_walking(event: ActorStoppedWalkingEvent) -> void:
	if event.actor_id != actor_id:
		return
	_is_walking = false
	_walked = 0
	queue_redraw()
