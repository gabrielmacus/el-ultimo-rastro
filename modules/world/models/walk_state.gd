class_name WalkState
extends RefCounted
## Por dónde viene caminando alguien que se mueve solo.

var direction := Vector2.ZERO   # hacia dónde ronda
var decides_in := 0.0   # segundos hasta elegir otro rumbo
var goes_to := Vector2.ZERO   # el próximo punto, si va a algún lado
var is_running := false   # si ese punto lo eligió para escapar
var looks_in := 0.0   # segundos hasta volver a mirar por dónde
var was_at := Vector2.ZERO   # desde dónde se cuenta si avanza
var tries_for := 0.0   # segundos que lleva caminando sin alejarse de ahí
var detour := Vector2.ZERO   # por dónde se destraba
var detours_for := 0.0   # segundos que le quedan de eso
