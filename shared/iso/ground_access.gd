class_name GroundAccess
extends Resource
## Por dónde se sube a una superficie elevada: una escalera o una rampa. En metros desde donde se apoya la cosa.

## Donde empieza, en el piso.
@export var foot := Vector2.ZERO
## Donde termina, ya arriba: justo en el borde.
@export var top := Vector2.ZERO
@export var width := 1.4


## Cuánto se lleva subido ahí: 0 al pie y 1 arriba.
func climbed_at(place: Vector2) -> float:
	return (place - foot).dot(top - foot) / foot.distance_squared_to(top)


## Si esa línea, seguida para los dos lados, pasa por ahí.
func is_in_line(place: Vector2) -> bool:
	return absf((place - foot).dot(foot.direction_to(top).orthogonal())) <= width / 2


func has(place: Vector2) -> bool:
	var climbed := climbed_at(place)
	return is_in_line(place) and climbed >= 0 and climbed <= 1
