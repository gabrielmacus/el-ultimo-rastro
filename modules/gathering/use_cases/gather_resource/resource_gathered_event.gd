class_name ResourceGatheredEvent
extends GameEvent
## Un explorador juntó un recurso.

var explorer_id: int
var source_id: int
var resource: ResourceType
var amount: int
var total: int   # cuánto lleva ahora
var energy_cost: int
var minutes: int   # cuánto del día llevó
var belonged_to: StringName   # el bando del dueño; vacío = de nadie


func _init(
		gatherer_id: int, gathered_from: int, gathered: ResourceType, gathered_amount: int, new_total: int,
		cost: int, spent_minutes: int, owner: StringName = &"",
) -> void:
	explorer_id = gatherer_id
	source_id = gathered_from
	resource = gathered
	amount = gathered_amount
	total = new_total
	energy_cost = cost
	minutes = spent_minutes
	belonged_to = owner
