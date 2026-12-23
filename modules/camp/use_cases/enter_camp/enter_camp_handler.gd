class_name EnterCampHandler
extends RefCounted
## Volver a entrar al campamento que ya está armado. No cuesta nada.

var _camp: CampData
var _is_near: IsNearCampHandler


func _init(camp: CampData, is_near: IsNearCampHandler) -> void:
	_camp = camp
	_is_near = is_near


func handle(position: Vector2) -> void:
	if _camp.is_inside or not _is_near.handle(position):
		return
	_camp.is_inside = true
	EventBus.publish(CampEnteredEvent.new())
