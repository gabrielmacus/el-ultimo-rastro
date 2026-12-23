class_name Steering
extends RefCounted
## Cómo camina alguien que se mueve solo, rodeando lo que tenga en el medio. Devuelve hacia dónde ir.

const LOOKS_EVERY := 0.2   # segundos entre que elige por dónde ir
const AHEAD := 4.0   # metros hasta donde mira para escapar
const WAYS := 16   # cuántos rumbos compara al escapar

var _find_way: FindWayHandler
var _random: RandomNumberGenerator


func _init(find_way: FindWayHandler, random: RandomNumberGenerator) -> void:
	_find_way = find_way
	_random = random


func go_to(state: WalkState, position: Vector2, target: Vector2) -> Vector2:
	if state.looks_in <= 0:
		state.looks_in = LOOKS_EVERY
		state.goes_to = _find_way.handle(position, target)
	return position.direction_to(state.goes_to)


## Compara rumbos y toma el que más lejos lo deja. Derecho antes que dando un rodeo, y derecho para atrás si da igual.
func run_from(state: WalkState, position: Vector2, threat: Vector2) -> Vector2:
	if state.looks_in <= 0:
		state.looks_in = LOOKS_EVERY
		var away := threat.direction_to(position)
		var farthest := -INF
		for i in WAYS:
			var place := position + away.rotated(TAU * i / WAYS) * AHEAD
			var distance := place.distance_to(threat)
			if distance > farthest + 0.01 and _find_way.is_clear(position, place):
				farthest = distance
				state.goes_to = place
		if farthest == -INF:
			state.goes_to = _find_way.handle(position, position + away * AHEAD)
	return position.direction_to(state.goes_to)


## Ronda sin rumbo fijo, pero tirando para un lado.
func roam(state: WalkState, position: Vector2, towards: Vector2, delta: float) -> Vector2:
	state.decides_in -= delta
	if state.decides_in <= 0 or not _find_way.is_clear(position, position + state.direction):
		state.decides_in = _random.randf_range(2, 4)
		state.direction = Vector2.ZERO
		if _random.randf() < 0.8:
			state.direction = _open_way(position, towards)
	return state.direction


# Cuanto más le cuesta encontrar lugar, más se abre. Si no hay, se queda quieto
func _open_way(position: Vector2, towards: Vector2) -> Vector2:
	for spread: float in [1.4, 1.4, 1.4, PI, PI, PI, PI, PI]:
		var direction := towards.rotated(_random.randf_range(-spread, spread))
		if _find_way.is_clear(position, position + direction):
			return direction
	return Vector2.ZERO
