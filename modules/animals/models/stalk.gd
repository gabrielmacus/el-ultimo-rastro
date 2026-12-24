class_name Stalk
extends RefCounted
## Cómo acecha uno: se mete en el pasto alto más cercano y se arrastra de pasto en pasto hacia el otro, quieto de a ratos.

const REACH := 5.0   # metros hasta donde busca pasto para esconderse
const HOP := 4.0   # metros: cuánto se corre de una vez
const CLOSER := 0.7   # metros que tiene que ganar para moverse
const CREEPS := 0.9   # metros por segundo, escondido
const LOOKS_EVERY := 0.5   # segundos
const ROUND := 3.0   # segundos que dura arrastrarse y quedarse quieto
const MOVES_FOR := 1.8   # de esos, cuántos se mueve
const IN_PLACE := 0.3   # metros
const NOWHERE := Vector2.INF

var _animals: AnimalRepository
var _steering: Steering


func _init(animals: AnimalRepository, steering: Steering) -> void:
	_animals = animals
	_steering = steering


## Si está en el pasto alto o tiene cerca, sin que quede encima del otro.
func has_cover(position: Vector2, prey: Vector2, apart: float) -> bool:
	return _covers(position) or _nearest(position, prey, apart) != NOWHERE


## A cuánto va, en metros por segundo.
func creep(animal: AnimalData, position: Vector2, prey: Vector2, delta: float) -> Vector2:
	animal.is_hidden = _covers(position)
	animal.hides_in -= delta
	if animal.hides_in <= 0:
		animal.hides_in = LOOKS_EVERY
		var next := _closer(position, prey) if animal.is_hidden else _nearest(position, prey, animal.type.pounces_from)
		animal.cover = next if next != NOWHERE else position
	if position.distance_to(animal.cover) <= IN_PLACE or (animal.is_hidden and fmod(animal.busy_for, ROUND) > MOVES_FOR):
		return Vector2.ZERO
	return _steering.go_to(animal, position, animal.cover) * (CREEPS if animal.is_hidden else animal.type.chase_speed)


func _nearest(from: Vector2, prey: Vector2, apart: float) -> Vector2:
	return _best(from, REACH, func(place: Vector2) -> float:
		return from.distance_to(place) if place.distance_to(prey) > apart else INF)


func _closer(from: Vector2, prey: Vector2) -> Vector2:
	return _best(from, HOP, func(place: Vector2) -> float:
		return place.distance_to(prey) if place.distance_to(prey) < from.distance_to(prey) - CLOSER else INF)


# El pasto al que se llega derecho y que menos cuesta. `cost_of` da INF si no sirve
func _best(from: Vector2, reach: float, cost_of: Callable) -> Vector2:
	var best := NOWHERE
	var lowest := INF
	for x in range(-ceili(reach), ceili(reach) + 1):
		for y in range(-ceili(reach), ceili(reach) + 1):
			var place := from.floor() + Vector2(x + 0.5, y + 0.5)
			var cost: float = cost_of.call(place)
			if cost < lowest and from.distance_to(place) <= reach and _covers(place) and _steering.is_open(from, place):
				lowest = cost
				best = place
	return best


func _covers(place: Vector2) -> bool:
	return _animals.map != null and _animals.map.terrain_at(Vector2i(place.floor())) == Terrain.Kind.TALL_GRASS
