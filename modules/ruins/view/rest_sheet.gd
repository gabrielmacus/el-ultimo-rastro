class_name RestSheet
extends Resource
## Cómo se ve a alguien durmiendo y levantándose: una hoja de una fila, con una pose por cuadro.

@export var texture: Texture2D
@export var columns := 1
## Dónde apoya, en píxeles de su cuadro. Es el mismo en todas.
@export var foot: Vector2
## Cada forma de dormir: la pose dormido, la inquieta y las que pasa hasta estar de pie.
@export var beds: Array[PackedInt32Array] = []


## Qué pose se ve cuando le falta esa parte para estar de pie: 1 = recién abre los ojos.
func rising(bed: int, left: float) -> int:
	var poses := beds[bed % beds.size()]
	return poses[clampi(1 + int((1 - left) * (poses.size() - 1)), 1, poses.size() - 1)]


## Dormido.
func asleep(bed: int) -> int:
	return beds[bed % beds.size()][0]


## Dormido, pero algo lo inquieta: mueve la cabeza.
func stirring(bed: int) -> int:
	return beds[bed % beds.size()][1]


## Aturdido, a medio levantar.
func stunned(bed: int) -> int:
	return beds[bed % beds.size()][-1]
