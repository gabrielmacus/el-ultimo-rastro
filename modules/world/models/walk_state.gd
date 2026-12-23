class_name WalkState
extends RefCounted
## Por dónde viene caminando alguien que se mueve solo.

var direction := Vector2.ZERO   # hacia dónde ronda
var decides_in := 0.0   # segundos hasta elegir otro rumbo
var goes_to := Vector2.ZERO   # el próximo punto, si va a algún lado
var looks_in := 0.0   # segundos hasta volver a mirar por dónde
