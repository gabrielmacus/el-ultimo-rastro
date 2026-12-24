class_name CheckSourceHandler
extends RefCounted
## Consulta: si se puede juntar de algo, y cuánto cuesta. Null si ya no está.

var _sources: SourceRepository
var _inventory: Inventory
var _effort: Effort


func _init(sources: SourceRepository, inventory: Inventory, effort: Effort) -> void:
	_sources = sources
	_inventory = inventory
	_effort = effort


func handle(explorer_id: int, source_id: int) -> SourceResult:
	if not _sources.has_source(source_id):
		return null
	var source := _sources.get_source(source_id)
	var fits := _inventory.room_for(source.type.resource, source.type.amount) > 0
	var has_energy := _effort.can_afford(explorer_id, source.type)
	return SourceResult.new(source_id, source, fits, has_energy, _effort.cost_of(source.type))
