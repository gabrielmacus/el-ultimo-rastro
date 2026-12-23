class_name LightFireHandler
extends RefCounted
## Encender la fogata de un campamento que se armó sin fuego.

var _camp: CampData
var _has_resources: HasResourcesHandler


func _init(camp: CampData, has_resources: HasResourcesHandler) -> void:
	_camp = camp
	_has_resources = has_resources


func handle() -> void:
	if not _camp.is_inside or _camp.has_fire or not _has_resources.handle(_camp.type.fire_cost):
		return
	_camp.has_fire = true
	EventBus.publish(FireLitEvent.new(_camp.type.fire_cost))
