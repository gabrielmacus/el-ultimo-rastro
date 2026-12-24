class_name GatherResourceHandler
extends RefCounted
## Juntar de algo una vez. No sabe si es un árbol o un río: mira su ficha.

var _sources: SourceRepository
var _inventory: Inventory
var _effort: Effort
var _knows: KnowsLoreHandler


func _init(sources: SourceRepository, inventory: Inventory, effort: Effort, knows: KnowsLoreHandler) -> void:
	_sources = sources
	_inventory = inventory
	_effort = effort
	_knows = knows


func handle(explorer_id: int, source_id: int) -> void:
	if not _sources.has_source(source_id):
		return
	var source := _sources.get_source(source_id)
	var resource := source.type.resource
	var is_known := source.type.amount_when_known > 0 and _knows.handle(explorer_id, source.type.known_by)
	var amount := _inventory.room_for(resource, source.type.amount_when_known if is_known else source.type.amount)
	if amount <= 0 or not _effort.can_afford(explorer_id, source.type):
		return

	_inventory.add(resource, amount)
	var is_depleted := _use(source_id, source)
	EventBus.publish(ResourceGatheredEvent.new(
		explorer_id, source_id, resource, amount, _inventory.amount_of(resource),
		_effort.cost_of(source.type), source.type.minutes, source.type.belongs_to))
	if is_depleted:
		EventBus.publish(SourceDepletedEvent.new(source_id))


# Devuelve si se agotó
func _use(source_id: int, source: SourceData) -> bool:
	if source.type.uses == 0:
		return false
	source.uses_left -= 1
	if source.uses_left > 0:
		return false
	_sources.remove(source_id)
	return true
