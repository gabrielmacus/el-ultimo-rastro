class_name CookHandler
extends RefCounted
## Cocinar algo en la fogata y comerlo ahí mismo. Cuánto cura lo dice su ficha.

var _camp: CampData
var _has_resources: HasResourcesHandler


func _init(camp: CampData, has_resources: HasResourcesHandler) -> void:
	_camp = camp
	_has_resources = has_resources


func can(item: ResourceType) -> bool:
	return _camp.is_inside and _camp.has_fire and item.health_when_cooked > 0 and _has_resources.handle({item: 1})


func handle(explorer_id: int, item: ResourceType) -> void:
	if can(item):
		EventBus.publish(ItemCookedEvent.new(explorer_id, item))
