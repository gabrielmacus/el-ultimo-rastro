class_name IsNearCampHandler
extends RefCounted
## Consulta: si el campamento está al alcance para entrar.

const REACH := 3.0   # metros

var _camp: CampData


func _init(camp: CampData) -> void:
	_camp = camp


func handle(position: Vector2) -> bool:
	return _camp.type != null and _camp.position.distance_to(position) <= REACH
