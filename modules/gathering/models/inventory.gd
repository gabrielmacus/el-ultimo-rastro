class_name Inventory
extends RefCounted
## Lo que lleva el grupo: cuánto de cada recurso.

var _amounts: Dictionary[ResourceType, int] = {}


func resources() -> Array[ResourceType]:
	return _amounts.keys()


func amount_of(resource: ResourceType) -> int:
	return _amounts.get(resource, 0)


func amount_of_family(family: StringName) -> int:
	var total := 0
	for resource in _amounts:
		if resource.family == family:
			total += _amounts[resource]
	return total


## Cuánto entra de lo que se quiere sumar.
func room_for(resource: ResourceType, amount: int) -> int:
	if resource.max_carried == 0:
		return amount
	return mini(amount, resource.max_carried - amount_of(resource))


func add(resource: ResourceType, amount: int) -> void:
	_amounts[resource] = amount_of(resource) + amount


func remove(resource: ResourceType, amount: int) -> void:
	_amounts[resource] = maxi(0, amount_of(resource) - amount)
