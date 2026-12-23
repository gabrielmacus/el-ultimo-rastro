class_name UseItemHandler
extends RefCounted
## Usar algo que se lleva encima. Qué hace lo dice su ficha, y lo aplica cada módulo.

var _can_use: CanUseHandler


func _init(can_use: CanUseHandler) -> void:
	_can_use = can_use


func handle(explorer_id: int, item: ResourceType) -> void:
	if _can_use.handle(explorer_id, item):
		EventBus.publish(ItemUsedEvent.new(explorer_id, item))
