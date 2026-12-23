class_name HasResourcesHandler
extends RefCounted
## Consulta: si alcanza para pagar un costo. La usan también otros módulos.

var _inventory: Inventory


func _init(inventory: Inventory) -> void:
	_inventory = inventory


func handle(cost: Dictionary[ResourceType, int]) -> bool:
	for resource in cost:
		if _inventory.amount_of(resource) < cost[resource]:
			return false
	return true
