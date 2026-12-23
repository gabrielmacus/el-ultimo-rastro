class_name BringResourcesHandler
extends RefCounted
## Suma a lo que lleva el grupo algo que no se juntó: el equipo de entrada, lo que deja un animal vencido.

var _inventory: Inventory


func _init(inventory: Inventory) -> void:
	_inventory = inventory


func handle(resources: Dictionary[ResourceType, int]) -> void:
	for resource in resources:
		_inventory.add(resource, _inventory.room_for(resource, resources[resource]))
		EventBus.publish(ResourceAmountChangedEvent.new(resource, _inventory.amount_of(resource)))
