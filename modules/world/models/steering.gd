class_name Steering
extends RefCounted
## Cómo camina alguien que se mueve solo, rodeando lo que tenga en el medio. Devuelve hacia dónde ir.

const LOOKS_EVERY := 0.2   # segundos entre que elige por dónde ir
const AHEAD := 4.0   # metros hasta donde mira para escapar
const WAYS := 16   # cuántos rumbos compara al escapar
const WORTH_TURNING := 1.0   # metros: cuánto mejor tiene que ser otro rumbo para dejar el que lleva
const ARRIVES := 0.5   # metros
const STUCK_AFTER := 1.5   # segundos caminando sin alejarse
const GETS_NOWHERE := 0.5   # metros
const DETOURS_FOR := 0.8   # segundos
const OTHER_WAY := PI / 3   # cuánto se aparta, por lo menos, de donde no puede avanzar

var _find_way: FindWayHandler
var _random: RandomNumberGenerator


func _init(find_way: FindWayHandler, random: RandomNumberGenerator) -> void:
	_find_way = find_way
	_random = random


func go_to(state: WalkState, position: Vector2, target: Vector2) -> Vector2:
	if state.looks_in <= 0:
		state.looks_in = LOOKS_EVERY
		state.goes_to = _find_way.handle(position, target)
		state.is_running = false
	return position.direction_to(state.goes_to)


## Si se puede ir derecho.
func is_open(from: Vector2, to: Vector2) -> bool:
	return _find_way.is_clear(from, to)


## Compara rumbos y toma el que más lejos lo deja de todos los que lo asustan. Derecho antes que dando un rodeo, y derecho
## para atrás si da igual. No cambia de rumbo por poco: si no, entre dos iría y vendría.
func run_from(state: WalkState, position: Vector2, threats: Array[Vector2]) -> Vector2:
	if state.looks_in <= 0:
		state.looks_in = LOOKS_EVERY
		var away := Vector2.ZERO
		for threat in threats:
			away += threat.direction_to(position) / maxf(threat.distance_to(position), 0.1)
		away = away.normalized() if not away.is_zero_approx() else Vector2.RIGHT
		var farthest := -INF
		if state.is_running and position.distance_to(state.goes_to) > ARRIVES and _find_way.is_clear(position, state.goes_to):
			farthest = _nearest(threats, state.goes_to) + WORTH_TURNING
		state.is_running = true
		for i in WAYS:
			var place := position + away.rotated(TAU * i / WAYS) * AHEAD
			var distance := _nearest(threats, place)
			if distance > farthest + 0.01 and _find_way.is_clear(position, place):
				farthest = distance
				state.goes_to = place
		if farthest == -INF:
			state.goes_to = _find_way.handle(position, position + away * AHEAD)
	return position.direction_to(state.goes_to)


## Ronda sin rumbo fijo, pero tirando para un lado.
func roam(state: WalkState, position: Vector2, towards: Vector2, delta: float) -> Vector2:
	state.decides_in -= delta
	state.is_running = false
	var is_blocked := not _find_way.is_clear(position, position + state.direction)
	if state.decides_in <= 0 or is_blocked:
		state.decides_in = _random.randf_range(2, 4)
		if is_blocked:
			towards = state.direction   # lo bordea, en vez de volver por donde vino
		state.direction = Vector2.ZERO
		if _random.randf() < 0.8:
			state.direction = _open_way(position, towards)
	return state.direction


## Lo mismo que iba a caminar, salvo que lleve un rato sin avanzar: entonces prueba para otro lado y después sigue.
func unstick(state: WalkState, position: Vector2, velocity: Vector2, delta: float) -> Vector2:
	if velocity.is_zero_approx() or position.distance_to(state.was_at) > GETS_NOWHERE:
		state.was_at = position
		state.tries_for = 0
	state.tries_for += delta
	state.detours_for -= delta
	if state.tries_for > STUCK_AFTER:
		state.tries_for = 0
		state.detours_for = DETOURS_FOR
		state.detour = _another_way(position, velocity.normalized())
		state.looks_in = 0
		state.is_running = false
	return state.detour * velocity.length() if state.detours_for > 0 and state.detour != Vector2.ZERO else velocity


func _nearest(places: Array[Vector2], from: Vector2) -> float:
	var shortest := INF
	for place in places:
		shortest = minf(shortest, place.distance_to(from))
	return shortest


# Hacia cualquier lado, menos hacia donde no puede avanzar. Si no hay, sigue como iba
func _another_way(position: Vector2, blocked: Vector2) -> Vector2:
	for i in 8:
		var direction := blocked.rotated(_random.randf_range(OTHER_WAY, TAU - OTHER_WAY))
		if _find_way.is_clear(position, position + direction):
			return direction
	return Vector2.ZERO


# Cuanto más le cuesta encontrar lugar, más se abre. Si no hay, se queda quieto
func _open_way(position: Vector2, towards: Vector2) -> Vector2:
	for spread: float in [1.4, 1.4, 1.4, PI, PI, PI, PI, PI]:
		var direction := towards.rotated(_random.randf_range(-spread, spread))
		if _find_way.is_clear(position, position + direction):
			return direction
	return Vector2.ZERO
