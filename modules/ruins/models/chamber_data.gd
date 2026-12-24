class_name ChamberData
extends RefCounted
## La sala de las paredes que se cierran: cuánto avanzaron, por dónde se entra y se sale, y lo que hay para frenarlas.

enum State { WAITING, CLOSING, OPENING, JAMMED }

var state := State.WAITING
var center: Vector2       # metros
var across: Vector2       # para qué lado avanzan: largo 1
var along: Vector2        # de la entrada a la salida
var half_wide: float      # metros del medio a cada pared, cuando están en su lugar
var half_long: float
var half: float           # metros del medio a cada pared, ahora
var waits := 0.0          # segundos de temblor hasta que arrancan
var hurry := 1.0          # cuánto más rápido van
var lurch := 0.0          # metros que les falta avanzar de un golpe
var doors: Array[Vector2i] = []   # las celdas que se tapan
var cells: Array[Vector2i] = []   # las del piso
var mechanisms: Array[MechanismData] = []


## En qué parte de la sala cae un lugar: x hacia las paredes, y hacia las puertas. En metros desde el medio.
func local(place: Vector2) -> Vector2:
	var from := place - center
	return Vector2(from.dot(across), from.dot(along))


func has_point(place: Vector2) -> bool:
	var spot := local(place)
	return absf(spot.x) <= half_wide and absf(spot.y) <= half_long


func column() -> MechanismData:
	for mechanism in mechanisms:
		if mechanism.is_column():
			return mechanism
	return null


## La palabra de la palanca que las frena: la misma que está dibujada en el piso.
func answer() -> WordType:
	for mechanism in mechanisms:
		if mechanism.is_right:
			return mechanism.word
	return null
