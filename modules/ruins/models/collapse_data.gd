class_name CollapseData
extends RefCounted
## Una ruina que se viene abajo: se cae primero lo que está más lejos de la salida, y el derrumbe va hacia ella.

var steps: Dictionary[Vector2i, float] = {}   # metros caminando hasta la salida, desde cada celda del piso
var limit := INF    # todo lo que está más lejos que esto ya se cayó
var waits := 0.0    # segundos que solo tiembla


## A cuántos metros de la salida queda una celda. Lo que no es piso, infinito.
func far(cell: Vector2i) -> float:
	return steps.get(cell, INF)
