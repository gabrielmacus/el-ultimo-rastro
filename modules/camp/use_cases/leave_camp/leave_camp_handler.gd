class_name LeaveCampHandler
extends RefCounted
## Salir del campamento sin dormir. Queda armado.

var _camp: CampData


func _init(camp: CampData) -> void:
	_camp = camp


func handle() -> void:
	if not _camp.is_inside:
		return
	_camp.is_inside = false
	EventBus.publish(CampLeftEvent.new())
