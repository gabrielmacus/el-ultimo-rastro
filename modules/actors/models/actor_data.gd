class_name ActorData
extends RefCounted
## Alguien que se mueve por el mundo: el jugador, un animal. Todos son la misma clase con distintos datos.

var position: Vector2      # metros
var speed: float           # metros por segundo
var facing := Vector2i(1, 1)   # hacia dónde mira, en el plano del mundo: una de ocho direcciones
var is_walking := false
var is_quiet := false   # camina despacio, sin hacer ruido
var is_held := false   # atrapado: no se puede mover
var held_at := Vector2.ZERO   # dónde
var held_wide := 0.0   # metros del medio al borde de lo que lo atrapó
var climbs_to := Vector2.INF   # si ya está saliendo, adónde
var is_seized := false   # un espasmo: no puede dar un paso
var is_lame := false   # rengo: va más despacio


func _init(initial_position: Vector2, initial_speed: float) -> void:
	position = initial_position
	speed = initial_speed
