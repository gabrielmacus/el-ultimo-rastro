class_name IsCampingHandler
extends RefCounted
## Consulta: si el grupo está adentro del campamento. La usan también otros módulos.

var _camp: CampData


func _init(camp: CampData) -> void:
	_camp = camp


func handle() -> bool:
	return _camp.is_inside
