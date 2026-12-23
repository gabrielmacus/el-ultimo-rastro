class_name GetCampHandler
extends RefCounted
## Consulta: cómo está el campamento. Solo para leer.

var _camp: CampData


func _init(camp: CampData) -> void:
	_camp = camp


func handle() -> CampData:
	return _camp
