class_name LoseHalfHandler
extends RefCounted
## Caer en un encuentro hace perder la mitad de cada recurso.

var _inventory: Inventory


func _init(inventory: Inventory) -> void:
	_inventory = inventory


func handle() -> void:
	for resource in _inventory.resources():
		_inventory.remove(resource, ceili(_inventory.amount_of(resource) / 2.0))
		EventBus.publish(ResourceAmountChangedEvent.new(resource, _inventory.amount_of(resource)))
