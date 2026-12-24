class_name CampData
extends RefCounted
## El campamento del grupo. Queda donde se armó hasta que se arma en otro lado: hay uno solo.

var type: CampType   # null = todavía no se armó ninguno
var position: Vector2   # metros. Antes del primero, donde empezó el grupo
var map: MapData   # donde se puede armar: a cielo abierto
var has_fire := false
var is_inside := false   # el grupo está adentro, eligiendo qué hacer


## Otro mapa: el campamento quedó atrás.
func leave_behind(new_map: MapData) -> void:
	map = new_map
	type = null
	has_fire = false
	position = map.start


func energy_from_sleeping() -> int:
	return type.sleep_with_fire if has_fire else type.sleep_without_fire


func energy_from_resting() -> int:
	return type.rest_with_fire if has_fire else type.rest_without_fire
