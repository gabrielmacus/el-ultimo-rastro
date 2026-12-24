class_name BrewHandler
extends RefCounted
## Preparar algo en la fogata y guardarlo.

var _camp: CampData
var _has_resources: HasResourcesHandler
var _knows: KnowsLoreHandler


func _init(camp: CampData, has_resources: HasResourcesHandler, knows: KnowsLoreHandler) -> void:
	_camp = camp
	_has_resources = has_resources
	_knows = knows


func can(explorer_id: int, brew: BrewType) -> bool:
	return _camp.is_inside and _camp.has_fire and _knows.handle(explorer_id, brew.lore) and _has_resources.handle(brew.ingredients)


func handle(explorer_id: int, brew: BrewType) -> void:
	if can(explorer_id, brew):
		EventBus.publish(ItemBrewedEvent.new(explorer_id, brew))
