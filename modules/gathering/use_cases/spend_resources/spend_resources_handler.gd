class_name SpendResourcesHandler
extends RefCounted
## Descuenta lo que costó algo que ya se hizo: la fogata, una carta, una comida.

var _inventory: Inventory


func _init(inventory: Inventory) -> void:
	_inventory = inventory


func handle(cost: Dictionary[ResourceType, int]) -> void:
	for resource in cost:
		_inventory.remove(resource, cost[resource])
		EventBus.publish(ResourceAmountChangedEvent.new(resource, _inventory.amount_of(resource)))
