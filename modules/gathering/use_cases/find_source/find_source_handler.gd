class_name FindSourceHandler
extends RefCounted
## Consulta: qué se puede juntar desde donde está el jugador. No modifica ni avisa nada.

const REACH := 1.4   # metros
const FROM_EDGE := 0.8   # y desde el borde de algo que no se atraviesa

var _sources: SourceRepository
var _inventory: Inventory
var _effort: Effort


func _init(sources: SourceRepository, inventory: Inventory, effort: Effort) -> void:
	_sources = sources
	_inventory = inventory
	_effort = effort


## Lo más cercano que esté al alcance, o null.
func handle(explorer_id: int, position: Vector2) -> SourceResult:
	var id := _sources.nearest(position, REACH, FROM_EDGE)
	if id == 0:
		return null
	var source := _sources.get_source(id)
	var fits := _inventory.room_for(source.type.resource, source.type.amount) > 0
	var has_energy := _effort.can_afford(explorer_id, source.type)
	return SourceResult.new(id, source, fits, has_energy, _effort.cost_of(source.type))
