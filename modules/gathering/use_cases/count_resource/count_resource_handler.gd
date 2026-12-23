class_name CountResourceHandler
extends RefCounted
## Consulta: cuánto se lleva de un recurso.

var _inventory: Inventory


func _init(inventory: Inventory) -> void:
	_inventory = inventory


func handle(resource: ResourceType) -> int:
	return _inventory.amount_of(resource)
